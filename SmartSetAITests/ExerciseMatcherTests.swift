import XCTest
@testable import SmartSetAI

@MainActor
final class ExerciseMatcherTests: XCTestCase {
    private let matcher = ExerciseMatcher()

    func testExactNameWinsOverLongerOnes() {
        XCTAssertEqual(
            matcher.match("bench", logged: ["Bench", "Incline Bench"]), .one("Bench")
        )
        XCTAssertEqual(matcher.match(" barbell squat "), .one("Barbell Squat"))
    }

    func testLooksInTheWorkoutThenTheLogThenTheLibrary() {
        let logged = ["Barbell Bench Press - Medium Grip", "Dumbbell Bench Press"]
        XCTAssertEqual(
            matcher.match("bench press", inWorkout: [logged[1]], logged: logged), .one(logged[1])
        )
        XCTAssertEqual(matcher.match("bench press", logged: logged), .several(logged))
        XCTAssertEqual(matcher.match("the barbell bench", logged: logged), .one(logged[0]))
    }

    func testIgnoresPluralsSpacesAndHyphens() {
        XCTAssertEqual(matcher.match("squats", logged: ["Barbell Squat"]), .one("Barbell Squat"))
        XCTAssertEqual(matcher.match("pull-ups", logged: ["Pullups"]), .one("Pullups"))
        XCTAssertEqual(matcher.match("leg press", logged: ["Leg Press"]), .one("Leg Press"))
    }

    func testLibraryGuessesStartWithWellKnownExercises() {
        guard case .several(let names) = matcher.match("squat") else { return XCTFail() }
        XCTAssertEqual(names.count, ExerciseMatcher.maxGuesses)
        XCTAssertTrue(names.prefix(3).contains("Barbell Squat"), "\(names)")
    }

    func testNoMatch() {
        XCTAssertEqual(matcher.match("zzz"), .none)
        XCTAssertEqual(matcher.match(""), .none)
        XCTAssertEqual(matcher.match("my exercise"), .none)
    }

    func testBestPrefersEquipmentTheUserHas() {
        let noBarbell = AvailableEquipment(missing: [.barbell])
        XCTAssertEqual(
            matcher.best(
                "bench press", logged: ["Barbell Bench Press - Medium Grip", "Dumbbell Bench Press"],
                available: noBarbell
            ),
            "Dumbbell Bench Press"
        )
        XCTAssertNil(matcher.best("zzz", logged: [], available: .everything))
    }
}
