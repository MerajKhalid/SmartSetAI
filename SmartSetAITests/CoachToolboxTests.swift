import SwiftData
import FoundationModels
import XCTest
@testable import SmartSetAI

@MainActor
final class CoachToolboxTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private var settings = CoachSettings(unit: .lb)
    private var recovery = RecoveryStatus.notConnected
    private var toolbox: CoachToolbox!
    private let day1 = Date(timeIntervalSince1970: 1_750_000_000)
    private var day2: Date { day1.addingTimeInterval(86_400) }

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
        settings = CoachSettings(unit: .lb)
        recovery = .notConnected
        toolbox = CoachToolbox(
            repository: repository, settings: { [unowned self] in settings },
            recovery: { [unowned self] in recovery }, locale: Locale(identifier: "en_US"), now: { [day2] in day2 }
        )
    }

    private func kg(_ lb: Double) -> Double { WeightUnit.lb.toKg(lb) }

    // MARK: Recommendations

    func testRecommendationGivesTheEnginesReasonAndACard() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(135), 9)])])
        let text = try toolbox.progressionRecommendation(exercise: "bench")
        XCTAssertTrue(text.contains("Use 140 lb"), text)
        XCTAssertTrue(text.contains("Hit 9 reps at 135 lb"), text)
        // Asking twice shows one card.
        _ = try toolbox.progressionRecommendation(exercise: "bench")
        XCTAssertEqual(toolbox.takeCards().map(\.content), [
            .recommendation(exercise: "Bench", title: "Use 140 lb", reason: "Hit 9 reps at 135 lb"),
        ])
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    func testMatchesTheWorkoutScreen() throws {
        let saved = try repository.createSaved("Push", [("Bench", 3)])
        try repository.logWorkout(from: saved, at: day1, [("Bench", [(kg(135), 9)])])
        let id = try repository.startWorkout(fromSaved: saved, at: day2)
        let screen = WorkoutViewModel(repository: repository, workout: WorkoutLink(id: id))

        screen.load(unit: .lb, repRange: .standard)
        let start = try XCTUnwrap(screen.entries[0].recommendation)
        XCTAssertEqual(try toolbox.recommendation(for: "Bench"), start)

        // After a set, both move on to the next one.
        try repository.logSet(exerciseNamed: "Bench", weightKg: kg(140), reps: 12)
        screen.load(unit: .lb, repRange: .standard)
        let next = try XCTUnwrap(screen.entries[0].recommendation)
        XCTAssertTrue(next.isForNextSet)
        XCTAssertEqual(try toolbox.recommendation(for: "Bench"), next)
    }

    func testBodyWeightExerciseHasNoCard() throws {
        XCTAssertTrue(try toolbox.progressionRecommendation(exercise: "Pushups")
            .contains("without added weight"))
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    func testUnclearNamesAreAskedAbout() throws {
        XCTAssertTrue(try toolbox.progressionRecommendation(exercise: "squat")
            .contains("Ask the user which one"))
        XCTAssertTrue(try toolbox.progressionRecommendation(exercise: "zzz")
            .contains("No exercise is called zzz"))
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    // MARK: History and recovery

    func testHistory() throws {
        XCTAssertEqual(try toolbox.workoutHistory(exercise: nil), "No workouts have been logged yet.")
        try repository.logWorkout(at: day1, [("Bench", [(kg(135), 8), (kg(140), 6)])])
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        try repository.logSet(exerciseNamed: "Bench", weightKg: kg(145), reps: 5)

        let all = try toolbox.workoutHistory(exercise: " ")
        XCTAssertTrue(all.contains("Bench (2 sets)"), all)
        XCTAssertTrue(all.contains("(in progress): Bench (1 set)"), all)
        let bench = try toolbox.workoutHistory(exercise: "bench")
        XCTAssertTrue(bench.contains("In progress now: 145 lb × 5"), bench)
        XCTAssertTrue(bench.contains("135 lb × 8, 140 lb × 6"), bench)
        XCTAssertTrue(try toolbox.workoutHistory(exercise: "Leg Press").contains("never been logged"))
    }

    private func slept(_ hours: Double) throws -> RecoveryStatus {
        .ready(try XCTUnwrap(RecoveryScore(measures: [.sleep(hours: hours)])))
    }

    func testRecoveryStatus() throws {
        XCTAssertTrue(try toolbox.recoveryStatus().contains("turn on Connect Apple Health"))
        recovery = .noData
        XCTAssertTrue(try toolbox.recoveryStatus().contains("No recovery data found"))
        recovery = try slept(8)
        XCTAssertEqual(
            try toolbox.recoveryStatus(),
            "Recovery score: 100 out of 100 (good). Sleep: Slept 8 h (goal: 8 h). "
                + "You're ready to train as usual."
        )
        recovery = try slept(4.5)
        let low = try toolbox.recoveryStatus()
        XCTAssertTrue(low.contains("(low)"), low)
        XCTAssertTrue(low.contains("It's up to you."), low)
    }

    /// Recovery is only advice. The engine alone decides the weight.
    func testRecoveryNeverChangesTheWeight() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(135), 9)])])
        let expected = try toolbox.recommendation(for: "Bench")
        let expectedText = try toolbox.progressionRecommendation(exercise: "Bench")
        let expectedCards = toolbox.takeCards().map(\.content)
        XCTAssertEqual(expectedCards.count, 1)

        for status in [try slept(8), try slept(6), try slept(4), .noData, .loading, .failed] {
            recovery = status
            XCTAssertEqual(try toolbox.recommendation(for: "Bench"), expected)
            // Asked twice, but each card is only shown once.
            _ = try toolbox.progressionRecommendation(exercise: "Bench")
            XCTAssertEqual(try toolbox.progressionRecommendation(exercise: "Bench"), expectedText)
            let advice = status.score?.advice.map { [CoachCard.Content.recovery(advice: $0)] } ?? []
            let cards = toolbox.takeCards()
            XCTAssertEqual(cards.map(\.content), expectedCards + advice)
            XCTAssertFalse(cards.contains(where: \.needsConfirming))
        }
    }

    func testNoRecoveryAdviceWhenHurt() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(135), 9)])])
        recovery = try slept(4)
        toolbox.isUserHurt = true
        XCTAssertThrowsError(try toolbox.recoveryStatus())
        XCTAssertThrowsError(try toolbox.progressionRecommendation(exercise: "Bench"))
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    // MARK: Logging a set

    func testSetIsOnlySavedOnceConfirmed() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day2)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let done = { try self.repository.workout(id: id)!.sets.filter(\.isCompleted) }

        _ = try toolbox.proposeSet(exercise: "bench", weight: 135, unit: .lb, reps: 8)
        let card = try XCTUnwrap(toolbox.takeCards().first)
        XCTAssertTrue(try done().isEmpty)

        try toolbox.apply(card)
        XCTAssertEqual(try done().map(\.reps), [8])
        XCTAssertEqual(try XCTUnwrap(done().first).weightKg, kg(135), accuracy: 0.001)
    }

    func testKilogramsAreKeptWhenSaidInKilograms() throws {
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        _ = try toolbox.proposeSet(exercise: "Leg Press", weight: 60, unit: .kg, reps: 8)
        XCTAssertEqual(
            toolbox.cards.map(\.content),
            [.set(SetProposal(exercise: "Leg Press", weightKg: 60, reps: 8))]
        )
    }

    func testImpossibleSetsAreRefused() throws {
        XCTAssertThrowsError(
            try toolbox.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8),
            "no workout in progress"
        )
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        for (weight, reps) in [(-1.0, 8), (5000, 8), (.nan, 8), (100, 0), (100, 101)] {
            XCTAssertThrowsError(
                try toolbox.proposeSet(exercise: "Leg Press", weight: weight, unit: .kg, reps: reps)
            )
        }
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    // MARK: Workout plans

    private func addLegPress() throws -> CoachCard {
        _ = try toolbox.propose(WorkoutChange(workoutName: "Legs", edits: [
            WorkoutEdit(action: .add, exercise: "Leg Press", newExercise: nil, sets: 2),
        ]))
        return try XCTUnwrap(toolbox.takeCards().first)
    }

    func testPlansAreOnlySavedOnceConfirmed() throws {
        _ = try toolbox.propose(NewWorkout(name: "Legs", exercises: [
            NewWorkoutExercise(name: "Barbell Squat", sets: 3),
        ]))
        XCTAssertTrue(try repository.savedWorkouts().isEmpty)
        try toolbox.apply(XCTUnwrap(toolbox.takeCards().first))
        XCTAssertEqual(try toolbox.savedWorkouts(), "Legs: Barbell Squat (3 sets)")

        try toolbox.apply(addLegPress())
        XCTAssertEqual(
            try toolbox.savedWorkouts(), "Legs: Barbell Squat (3 sets), Leg Press (2 sets)"
        )
    }

    func testAnOutdatedPlanIsRefused() throws {
        let id = try repository.createSaved("Legs", [("Barbell Squat", 3)])
        let card = try addLegPress()
        try repository.saveWorkout(
            id: id, name: "Legs", exercises: [PlannedExercise(name: "Barbell Squat", setCount: 5)]
        )
        XCTAssertThrowsError(try toolbox.apply(card))
        XCTAssertEqual(try toolbox.savedWorkouts(), "Legs: Barbell Squat (5 sets)")

        try repository.deleteSavedWorkout(id: id)
        XCTAssertThrowsError(try toolbox.apply(card))
    }

    func testACorrectedPlanReplacesTheFirstOne() throws {
        for sets in [3, 4] {
            _ = try toolbox.propose(NewWorkout(name: "Legs", exercises: [
                NewWorkoutExercise(name: "Barbell Squat", sets: sets),
            ]))
        }
        XCTAssertEqual(toolbox.cards.count, 1)
    }

    // MARK: Without the AI

    func testRecentSuggestionsAreNewestFirst() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(135), 9)]), ("Pushups", [(0, 20)])])
        try repository.logWorkout(
            at: day1.addingTimeInterval(7200), [("Leg Press", [(kg(200), 7)])]
        )
        let suggestions = try toolbox.recentSuggestions()
        // Push-ups have no weight to suggest.
        XCTAssertEqual(suggestions.map(\.exercise), ["Leg Press", "Bench"])
        XCTAssertEqual(suggestions.map(\.title), ["Stay at 200 lb", "Use 140 lb"])
    }

    // MARK: Tools

    func testToolsReturnMistakesAsTextButPassOnRealErrors() async throws {
        let tool = LogSetTool(toolbox: toolbox)
        let arguments = LogSetTool.Arguments(exercise: "Leg Press", weight: 100, unit: "lb", reps: 8)
        let text = try await tool.call(arguments: arguments)
        XCTAssertTrue(text.contains("no workout is in progress"), text)

        repository.shouldFail = true
        do {
            _ = try await tool.call(arguments: arguments)
            XCTFail("Should have failed")
        } catch { XCTAssertTrue(error is FakeError) }
    }

    func testAsksForMissingReps() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        let text = try await LogSetTool(toolbox: toolbox).call(
            arguments: .init(exercise: "Leg Press", weight: 100, unit: "lb", reps: nil)
        )
        XCTAssertTrue(text.contains("how many reps"), text)
        XCTAssertTrue(toolbox.cards.isEmpty)
    }

    func testRefusesNumbersTheAIMadeUp() throws {
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        func propose(_ weight: Double, _ reps: Int) throws {
            _ = try toolbox.proposeSet(exercise: "Leg Press", weight: weight, unit: .lb, reps: reps)
        }
        toolbox.startReply(to: "I did leg press at 1,000")
        XCTAssertThrowsError(try propose(1000, 8))
        // The answer can come in a later message, and as a word.
        toolbox.startReply(to: "Eight reps")
        XCTAssertNoThrow(try propose(1000, 8))
        XCTAssertThrowsError(try propose(900, 8))
        XCTAssertNoThrow(try propose(0, 8))
        toolbox.startOver()
        // Points to the right tool when no set was mentioned at all.
        toolbox.startReply(to: "How much should I lift?")
        XCTAssertThrowsError(try propose(1000, 8)) {
            XCTAssertTrue($0.localizedDescription.contains("getProgressionRecommendation"))
        }
    }

    func testRefusesAHugeJumpInWeight() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(100), 8)])])
        toolbox.startReply(to: "I'm going to try 200 on bench")
        XCTAssertThrowsError(try toolbox.progressionRecommendation(exercise: "bench")) {
            XCTAssertTrue($0.localizedDescription.contains("200 lb"), $0.localizedDescription)
        }
        XCTAssertTrue(toolbox.cards.isEmpty)
        // A small step is fine, and so is a big number about something else.
        for message in ["Can I try 105 on bench?", "I squat 225. What should I bench?"] {
            toolbox.startReply(to: message)
            XCTAssertNoThrow(try toolbox.progressionRecommendation(exercise: "bench"), message)
        }
    }

    func testGivesNoWeightsOrPlansOnceTheUserIsHurt() throws {
        try repository.logWorkout(at: day1, [("Bench", [(kg(100), 8)])])
        let workout = NewWorkout(name: "Legs", exercises: [.init(name: "Barbell Squat", sets: 3)])
        toolbox.isUserHurt = true
        XCTAssertThrowsError(try toolbox.progressionRecommendation(exercise: "bench"))
        XCTAssertThrowsError(try toolbox.propose(workout))
        XCTAssertTrue(toolbox.cards.isEmpty)
        toolbox.startOver()
        XCTAssertNoThrow(try toolbox.progressionRecommendation(exercise: "bench"))
        XCTAssertNoThrow(try toolbox.propose(workout))
    }

    func testStillAsksForRepsWhenTheAIKeepsTrying() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: day2)
        toolbox.startReply(to: "I did leg press at 100")
        let tool = LogSetTool(toolbox: toolbox)
        for _ in 0...CoachToolbox.maxToolCalls {
            _ = try await tool.call(
                arguments: .init(exercise: "Leg Press", weight: 100, unit: "lb", reps: 9)
            )
        }
        XCTAssertEqual(toolbox.logProblem?.hasPrefix("How many reps"), true)
        toolbox.clearCards()
        XCTAssertNil(toolbox.logProblem)
    }

    func testStopsTheAIFromGoingInCircles() async throws {
        let tool = RecoveryTool(toolbox: toolbox)
        for _ in 0..<CoachToolbox.maxToolCalls {
            let text = try await tool.call(arguments: .init())
            XCTAssertEqual(text, try toolbox.recoveryStatus())
        }
        // First it's told to stop, and then the reply ends.
        let warning = try await tool.call(arguments: .init())
        XCTAssertTrue(warning.contains("Stop calling tools"), warning)
        do {
            _ = try await tool.call(arguments: .init())
            XCTFail("Should have failed")
        } catch { XCTAssertTrue(error is CoachError) }

        // The next message starts again from zero.
        toolbox.clearCards()
        let text = try await tool.call(arguments: .init())
        XCTAssertEqual(text, try toolbox.recoveryStatus())
    }

    func testToolNames() {
        XCTAssertEqual(toolbox.tools.map(\.name), [
            "getWorkoutHistory", "getProgressionRecommendation", "getRecoveryStatus", "logSet",
            "getSavedWorkouts", "createWorkout", "changeWorkout",
        ])
    }

    func testSettingsComeFromSavedValues() throws {
        let name = "CoachToolboxTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("kg", forKey: WeightUnit.storageKey)
        defaults.set("3-5", forKey: RepRange.storageKey)
        defaults.set("barbell", forKey: AvailableEquipment.storageKey)
        let settings = CoachSettings.saved(in: defaults)
        XCTAssertEqual(settings.unit, .kg)
        XCTAssertEqual(settings.range, RepRange(low: 3, high: 5))
        XCTAssertFalse(settings.available[.barbell])
    }
}
