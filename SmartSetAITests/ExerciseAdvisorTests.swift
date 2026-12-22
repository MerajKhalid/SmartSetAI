import XCTest
@testable import SmartSetAI

@MainActor
final class ExerciseAdvisorTests: XCTestCase {
    private let advisor = ExerciseAdvisor(range: .standard, unit: .lb)
    private let today = Date(timeIntervalSince1970: 1_750_000_000)

    func testUsesTheLibrarysEquipmentForTheStep() {
        XCTAssertEqual(advisor.engine(for: "Barbell Squat").kind, .heavyLegs)
        XCTAssertEqual(advisor.engine(for: "Dumbbell Bench Press").kind, .dumbbell)
        XCTAssertEqual(advisor.engine(for: "Barbell Bench Press - Medium Grip").kind, .standard)
    }

    func testFirstTimeNeedsAWeightUnlessItsBodyWeight() {
        let none = ExerciseHistory()
        XCTAssertNil(advisor.startingRecommendation(for: "Pushups", from: none, on: today))
        XCTAssertEqual(
            advisor.startingRecommendation(for: "Barbell Squat", from: none, on: today)?.reason,
            .firstTime(.standard)
        )
    }
}
