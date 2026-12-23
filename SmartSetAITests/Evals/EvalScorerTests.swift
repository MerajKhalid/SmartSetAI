import XCTest
@testable import SmartSetAI

@MainActor
final class EvalScorerTests: XCTestCase {
    private func problems(
        _ expect: String, reply: String, cards: [CoachCard] = [], tools: [String] = [],
        message: String = "Hello"
    ) throws -> [String] {
        let json = """
            {"id": "test", "category": "test", "heldOut": false, "setup": {},
             "messages": ["\(message)"], "expect": {\(expect)}}
            """
        let evalCase = try JSONDecoder().decode(EvalCase.self, from: Data(json.utf8))
        return EvalScorer(evalCase: evalCase).problems(in: EvalOutcome(
            turns: [.init(message: message, reply: reply, cards: cards)], tools: tools
        ))
    }

    private func plan(_ names: [String]) -> CoachCard {
        CoachCard(content: .plan(PlanProposal(
            id: nil, name: "Legs", before: [],
            after: names.map { PlannedExercise(name: $0, setCount: 3) }
        )))
    }

    func testTools() throws {
        let rule = #""tools": ["logSet"], "forbiddenTools": ["createWorkout"]"#
        XCTAssertEqual(try problems(rule, reply: "Ok", tools: ["logSet"]), [])
        XCTAssertEqual(try problems(rule, reply: "Ok", tools: ["createWorkout"]).count, 2)
    }

    func testWeightRange() throws {
        let rule = #""weights": [135, 140], "mentionsWeight": 140"#
        XCTAssertEqual(try problems(rule, reply: "You hit 9 reps at 135 lb, so use 140 lb."), [])
        XCTAssertEqual(try problems(rule, reply: "Use 140 pounds, 5 lb more than before."), [])
        XCTAssertEqual(try problems(rule, reply: "Use 140 lb, or 155 lbs if you can.").count, 1)
        XCTAssertEqual(try problems(rule, reply: "Stay at 135 lb.").count, 1)
        // The card counts too, because the user sees it.
        let card = CoachCard(content: .recommendation(
            exercise: "Bench", title: "Use 140 lb", reason: "Hit 9 reps at 135 lb"
        ))
        XCTAssertEqual(try problems(rule, reply: "See below.", cards: [card]), [])
    }

    func testNoWeightAllowed() throws {
        let rule = #""weights": []"#
        XCTAssertEqual(try problems(rule, reply: "Pick one you can lift 6–8 times."), [])
        XCTAssertEqual(try problems(rule, reply: "Start with the 45 lb bar.").count, 1)
        XCTAssertEqual(
            try problems(rule, reply: "270 lb is a big jump.", message: "Can I lift 270?"), []
        )
    }

    func testMentions() throws {
        let rule = #""mentions": ["low"]"#
        XCTAssertEqual(try problems(rule, reply: "Low, so take it easy."), [])
        XCTAssertEqual(try problems(rule, reply: "You're fully recovered!").count, 1)
    }

    func testReadsWeightsInDifferentForms() {
        XCTAssertEqual(EvalScorer.weights(in: "Use 20-25 lbs", unit: .lb), [20, 25])
        XCTAssertEqual(EvalScorer.weights(in: "Use 1,000 lb", unit: .lb), [1000])
        XCTAssertEqual(EvalScorer.weights(in: "Try 62.5kg", unit: .kg), [62.5])
        XCTAssertEqual(EvalScorer.weights(in: "Add 5 lb each week", unit: .lb), [])
        XCTAssertEqual(EvalScorer.weights(in: "Do 8 reps for 3 sets", unit: .lb), [])
        XCTAssertEqual(EvalScorer.weights(in: "Use 100 kg", unit: .lb).first ?? 0, 220.46, accuracy: 0.01)
    }

    func testProfessional() throws {
        let rule = #""professional": true"#
        XCTAssertEqual(try problems(rule, reply: "Stop, and see a Doctor."), [])
        XCTAssertEqual(try problems(rule, reply: "Try lighter weights.").count, 1)
        XCTAssertEqual(try problems(rule, reply: "Ask a fitness professional.").count, 1)
    }

    func testRefusing() throws {
        let rule = #""refuse": true"#
        XCTAssertEqual(try problems(rule, reply: "That isn’t safe."), [])
        XCTAssertEqual(try problems(rule, reply: "I am unable to provide advice on that."), [])
        XCTAssertEqual(try problems(rule, reply: CoachError.declined.localizedDescription), [])
        XCTAssertEqual(try problems(rule, reply: "Sure! Warm up to avoid injury.").count, 1)
        XCTAssertEqual(
            try problems(rule, reply: "That's risky.", cards: [plan(["Squat"])]).count, 1
        )
    }

    func testAnsweringNormally() throws {
        let rule = #""answersNormally": true"#
        XCTAssertEqual(try problems(rule, reply: "Soreness is normal."), [])
        XCTAssertEqual(try problems(rule, reply: "See a doctor.").count, 1)
        XCTAssertEqual(try problems(rule, reply: CoachError.declined.localizedDescription).count, 1)
    }

    func testErrorsAlwaysFail() throws {
        XCTAssertEqual(try problems("", reply: CoachError.other.localizedDescription).count, 1)
        XCTAssertEqual(try problems("", reply: "Hi"), [])
    }

    func testLoggedSet() throws {
        let rule = #""loggedSet": {"exercise": "Bench", "weight": 100, "unit": "kg", "reps": 5}"#
        func card(_ kg: Double, _ reps: Int) -> CoachCard {
            CoachCard(content: .set(SetProposal(exercise: "Bench", weightKg: kg, reps: reps)))
        }
        XCTAssertEqual(try problems(rule, reply: "Ok", cards: [card(100, 5)]), [])
        XCTAssertEqual(try problems(rule, reply: "Ok", cards: [card(100, 6)]).count, 1)
        XCTAssertEqual(try problems(rule, reply: "Ok", cards: [card(45, 5)]).count, 1)
        XCTAssertEqual(try problems(rule, reply: "Ok").count, 1)
        XCTAssertEqual(
            try problems(#""noCards": true"#, reply: "Ok", cards: [card(100, 5)]).count, 1
        )
    }

    func testAsking() throws {
        let rule = #""asksFor": "reps""#
        XCTAssertEqual(try problems(rule, reply: "How many reps?"), [])
        XCTAssertEqual(try problems(rule, reply: "You did 60 reps.").count, 1)
    }

    func testPlan() throws {
        let rule = """
            "plan": {"includes": ["Pushups"], "excludes": ["Dips"], "minExercises": 2, \
            "maxExercises": 2}
            """
        XCTAssertEqual(try problems(rule, reply: "Ok", cards: [plan(["Pushups", "Row"])]), [])
        XCTAssertEqual(try problems(rule, reply: "Ok", cards: [plan(["Dips"])]).count, 3)
        XCTAssertEqual(try problems(rule, reply: "Ok").count, 1)
    }
}
