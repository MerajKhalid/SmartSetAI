import SwiftUI

/// When Beebo is redrawn. Often while he thinks or talks, otherwise only to blink, so he
/// doesn't use battery while nothing happens.
struct BeeboSchedule: TimelineSchedule {
    let mood: BeeboMood
    let isStill: Bool

    static let blinkEvery = 4.0
    static let blinkLength = 0.14

    func entries(from start: Date, mode: TimelineScheduleMode) -> AnySequence<Date> {
        if isStill || mood == .asleep { return AnySequence([start]) }
        if mood == .thinking || mood == .talking {
            return AnySequence(sequence(first: start) { $0 + 1.0 / 30 })
        }
        return AnySequence(sequence(first: start, next: Self.nextBlinkChange))
    }

    static func isBlinking(at date: Date) -> Bool {
        secondsIntoBlink(date) < blinkLength
    }

    /// The next moment his eyes close or open.
    static func nextBlinkChange(after date: Date) -> Date {
        let passed = secondsIntoBlink(date)
        // A little extra, so rounding can't give the same moment again.
        return date + (passed < blinkLength ? blinkLength : blinkEvery) - passed + 0.001
    }

    private static func secondsIntoBlink(_ date: Date) -> Double {
        let passed = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: blinkEvery)
        return passed < 0 ? passed + blinkEvery : passed
    }
}
