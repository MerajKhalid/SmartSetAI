import XCTest
@testable import SmartSetAI

final class PersonalRecordTests: XCTestCase {
    private func isRecord(_ kg: Double, _ others: [Double], name: String = "Bench") -> Bool {
        PersonalRecord.isRecord(weightKg: kg, exerciseName: name, otherWeightsKg: others)
    }

    func testOnlyAHeavierSetIsARecord() {
        XCTAssertTrue(isRecord(62.5, [50, 60]))
        XCTAssertFalse(isRecord(60, [50, 60]))
        XCTAssertFalse(isRecord(55, [50, 60]))
    }

    func testTheFirstSetEverIsNotARecord() {
        XCTAssertFalse(isRecord(60, []))
    }

    func testBodyWeightIsNotARecord() {
        XCTAssertFalse(isRecord(0, [0]))
        // Adding a belt for the first time is.
        XCTAssertTrue(isRecord(5, [0]))
    }

    func testAssistedExercisesAreSkipped() {
        XCTAssertFalse(isRecord(30, [20], name: "Assisted Pull-Up"))
    }

    func testConversionRoundingIsNotARecord() {
        XCTAssertFalse(isRecord(61.2350001, [61.235]))
    }
}
