import SwiftUI
import XCTest
@testable import SmartSetAI

@MainActor
final class BeeboScheduleTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 1001)

    private func dates(_ mood: BeeboMood, isStill: Bool = false, count: Int) -> [Date] {
        Array(BeeboSchedule(mood: mood, isStill: isStill).entries(from: start, mode: .normal).prefix(count))
    }

    func testRestingOnlyRedrawsToBlink() {
        let dates = dates(.listening, count: 7)
        XCTAssertEqual(dates.map(BeeboSchedule.isBlinking), [false, true, false, true, false, true, false])
        XCTAssertEqual(dates[5].timeIntervalSince(dates[1]), 2 * BeeboSchedule.blinkEvery, accuracy: 0.01)
    }

    func testThinkingMovesSmoothlyAndReduceMotionStandsStill() {
        XCTAssertEqual(dates(.thinking, count: 31)[30].timeIntervalSince(start), 1, accuracy: 0.01)
        XCTAssertEqual(dates(.thinking, isStill: true, count: 5), [start])
        XCTAssertEqual(dates(.asleep, count: 5), [start])
    }
}
