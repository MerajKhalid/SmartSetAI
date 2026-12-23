import Foundation

/// How recovered the user seems today, from 0 to 100. Plain rules of thumb, not medical advice.
/// Only ever shown as advice: `ProgressionEngine` doesn't know about it, so it can't change a
/// suggested weight.
struct RecoveryScore: Equatable {
    enum Level { case good, bitLow, low }

    enum Measure: Equatable {
        case sleep(hours: Double)
        case heartRateVariability(today: Double, usual: Double)
        case restingHeartRate(today: Double, usual: Double)
        case workouts(minutes: Double)

        /// How much it counts. Measures without data are left out, so these are relative.
        var weight: Double {
            switch self {
            case .sleep: 40
            case .heartRateVariability: 30
            case .restingHeartRate: 20
            case .workouts: 10
            }
        }

        /// 0 to 100.
        var score: Double {
            let fraction = switch self {
            case .sleep(let hours): (hours - 4) / 4
            case .heartRateVariability(let today, let usual): (today / usual - 0.5) / 0.5
            case .restingHeartRate(let today, let usual): 1 - (today - usual) / 10
            case .workouts(let minutes): 1 - (minutes - 60) / 120
            }
            return min(max(fraction, 0), 1) * 100
        }
    }

    static let goodFrom = 70
    static let bitLowFrom = 40
    static let usualDays = 28
    static let minimumUsualDays = 7

    let value: Int
    let measures: [Measure]

    var level: Level {
        value >= Self.goodFrom ? .good : value >= Self.bitLowFrom ? .bitLow : .low
    }

    /// The low measure that pulled the score down most. Nil when the score is good.
    var mainCause: Measure? {
        guard level != .good else { return nil }
        return measures.filter { $0.score < Double(Self.goodFrom) }
            .max { $0.weight * (100 - $0.score) < $1.weight * (100 - $1.score) }
    }

    /// Nil when there's too little to go on. Workouts alone say nothing about recovery.
    init?(measures: [Measure]) {
        let hasBodyData = measures.contains {
            if case .workouts = $0 { return false }
            return true
        }
        guard hasBodyData else { return nil }
        let total = measures.reduce(0) { $0 + $1.weight * $1.score }
        value = Int((total / measures.reduce(0) { $0 + $1.weight }).rounded())
        self.measures = measures
    }

    init?(from data: HealthData, now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              // Covers people who go to bed early. What was measured since then counts as today's.
              let evening = calendar.date(byAdding: .hour, value: 18, to: yesterday),
              let usualStart = calendar.date(byAdding: .day, value: -Self.usualDays, to: today)
        else { return nil }

        var measures: [Measure] = []
        let asleep = Self.duration(of: data.sleep, from: evening, to: now)
        if asleep > 0 { measures.append(.sleep(hours: asleep / 3600)) }

        func compare(_ samples: [HealthData.Sample]) -> (today: Double, usual: Double)? {
            let latest = samples.filter { $0.date >= evening && $0.date <= now }.map(\.value)
            let earlier = samples.filter { $0.date >= usualStart && $0.date < evening }
            // One number per day, so a day with many readings doesn't count for more.
            let days = Dictionary(grouping: earlier) { calendar.startOfDay(for: $0.date) }
                .values.compactMap { Self.median($0.map(\.value)) }
            guard days.count >= Self.minimumUsualDays, let today = Self.median(latest),
                  let usual = Self.median(days), usual > 0 else { return nil }
            return (today, usual)
        }
        if let hrv = compare(data.heartRateVariability) {
            measures.append(.heartRateVariability(today: hrv.today, usual: hrv.usual))
        }
        if let heartRate = compare(data.restingHeartRate) {
            measures.append(.restingHeartRate(today: heartRate.today, usual: heartRate.usual))
        }
        // No workouts at all may mean that they can't be read, rather than a rest day.
        if !data.workouts.isEmpty {
            let trained = Self.duration(of: data.workouts, from: yesterday, to: today)
            measures.append(.workouts(minutes: trained / 60))
        }
        self.init(measures: measures)
    }

    // MARK: - Helpers

    /// Seconds covered between two dates. A watch and a phone often record the same time, so
    /// overlaps count once.
    private static func duration(
        of intervals: [DateInterval], from start: Date, to end: Date
    ) -> TimeInterval {
        var total = 0.0
        var covered = start
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            let from = max(interval.start, covered)
            let to = min(interval.end, end)
            guard to > from else { continue }
            total += to.timeIntervalSince(from)
            covered = to
        }
        return total
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2)
            ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
