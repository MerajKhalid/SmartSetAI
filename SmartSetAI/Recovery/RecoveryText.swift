import Foundation

extension RecoveryScore {
    /// For example "55, a bit low".
    var summary: String { "\(value), \(level.text)" }

    /// Shown next to weight suggestions. Never names a weight, so it can't be mistaken for one.
    /// Nil when the score is good.
    var advice: String? {
        guard let mainCause else { return nil }
        let start = "Your recovery is \(level.text): \(mainCause.cause)."
        return level == .low
            ? "\(start) Consider going lighter today. It's up to you."
            : "\(start) Take it easier if you feel tired."
    }
}

extension RecoveryScore.Level {
    var text: String {
        switch self {
        case .good: "good"
        case .bitLow: "a bit low"
        case .low: "low"
        }
    }
}

extension RecoveryScore.Measure {
    var title: String {
        switch self {
        case .sleep: "Sleep"
        case .heartRateVariability: "Heart rate variability"
        case .restingHeartRate: "Resting heart rate"
        case .workouts: "Workouts yesterday"
        }
    }

    /// The numbers behind the score.
    var detail: String {
        switch self {
        case .sleep(let hours): "Slept \(Self.duration(minutes: hours * 60)) (goal: 8 h)"
        case .heartRateVariability(let today, let usual):
            "\(Self.whole(today)) ms (usually \(Self.whole(usual)) ms)"
        case .restingHeartRate(let today, let usual):
            "\(Self.whole(today)) bpm (usually \(Self.whole(usual)) bpm)"
        case .workouts(let minutes): minutes < 1 ? "None" : Self.duration(minutes: minutes)
        }
    }

    fileprivate var cause: String {
        switch self {
        case .sleep(let hours): "you slept \(Self.duration(minutes: hours * 60))"
        case .heartRateVariability: "your heart rate variability is below your usual"
        case .restingHeartRate: "your resting heart rate is above your usual"
        case .workouts(let minutes): "you trained for \(Self.duration(minutes: minutes)) yesterday"
        }
    }

    private static func whole(_ number: Double) -> String { "\(Int(number.rounded()))" }

    private static func duration(minutes: Double) -> String {
        let total = Int(minutes.rounded())
        let (hours, rest) = (total / 60, total % 60)
        if hours == 0 { return "\(rest) min" }
        return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
    }
}

extension RecoveryStatus {
    /// Short enough for a row.
    var summary: String {
        switch self {
        case .notConnected: "Not connected"
        case .notSupported: "Not available"
        case .loading: "Checking…"
        case .noData: "No data"
        case .failed: "Couldn't check"
        case .ready(let score): score.summary
        }
    }

    /// Why there's no score. Nil when there is one.
    var explanation: String? {
        switch self {
        case .notConnected:
            "Recovery isn't connected. To use it, turn on Connect Apple Health in Settings, in the "
                + "Today tab."
        case .notSupported: "This device doesn't have Apple Health."
        case .loading: "Recovery is still being checked. Try again in a moment."
        case .noData:
            "No recovery data found for today. Check that SmartSetAI is allowed to read it in the "
                + "Health app, or wear a watch to bed."
        case .failed: "Apple Health couldn't be read. Try again later."
        case .ready: nil
        }
    }
}
