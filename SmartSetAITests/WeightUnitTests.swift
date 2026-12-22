import XCTest
@testable import SmartSetAI

@MainActor
final class WeightUnitTests: XCTestCase {
    private let us = Locale(identifier: "en_US")

    func testPoundsConvertToKilograms() {
        XCTAssertEqual(WeightUnit.lb.toKg(100), 45.359237, accuracy: 0.000001)
    }

    func testKilogramsAreUnchanged() {
        XCTAssertEqual(WeightUnit.kg.toKg(61.25), 61.25)
        XCTAssertEqual(WeightUnit.kg.fromKg(61.25), 61.25)
    }

    func testPoundsSurviveRoundTripForDisplay() {
        XCTAssertEqual(WeightUnit.lb.format(kg: WeightUnit.lb.toKg(135), locale: us), "135 lb")
    }

    func testFormattingKeepsUpToTwoDecimals() {
        XCTAssertEqual(WeightUnit.kg.format(kg: 61.25, locale: us), "61.25 kg")
        XCTAssertEqual(WeightUnit.kg.format(kg: 0, locale: us), "0 kg")
    }

    func testFormattingCanDropDecimals() {
        XCTAssertEqual(WeightUnit.kg.format(kg: 2700.48, maxDecimals: 0, locale: us), "2,700 kg")
    }

    func testEditableTextIsJustTheNumber() {
        XCTAssertEqual(WeightUnit.kg.editableText(kg: 1234.5, locale: us), "1234.5")
        XCTAssertEqual(
            WeightUnit.kg.editableText(kg: 62.5, locale: Locale(identifier: "de_DE")), "62,5"
        )
    }

    func testDefaultUnitFollowsRegion() {
        XCTAssertEqual(WeightUnit.regionDefault(for: us), .lb)
        XCTAssertEqual(WeightUnit.regionDefault(for: Locale(identifier: "de_DE")), .kg)
    }
}
