import Foundation

/// The "reps I aim for" setting. A string raw value such as "6-8" lets `@AppStorage` save it.
struct RepRange: RawRepresentable, Equatable {
    static let storageKey = "repRange"
    /// Key for the switch that turns suggestions on or off.
    static let suggestionsKey = "suggestsProgression"
    static let limits = 1...30
    static let standard = RepRange(low: 6, high: 8)

    let low: Int
    let high: Int

    /// Out of range numbers are moved to the nearest allowed one.
    init(low: Int, high: Int) {
        self.low = Self.limits.clamp(low)
        self.high = max(self.low, Self.limits.clamp(high))
    }

    init?(rawValue: String) {
        let parts = rawValue.split(separator: "-", omittingEmptySubsequences: false).map { Int($0) }
        guard parts.count == 2, let low = parts[0], let high = parts[1], low <= high else { return nil }
        self.init(low: low, high: high)
    }

    var rawValue: String { "\(low)-\(high)" }

    /// For example "6–8", or just "5" when both ends are the same.
    var text: String { low == high ? "\(low)" : "\(low)–\(high)" }

    /// Tells the user what the range does.
    var explanation: String {
        let heavier = "If your first set at your heaviest weight reaches \(high + 1) reps, you'll be told to go heavier."
        // Nobody logs a set of 0 reps, so a low of 1 never suggests going lighter.
        guard low > 1 else { return heavier }
        return heavier + " At \(low - 1) or fewer, you'll be told to go lighter."
    }

    func clamp(_ reps: Int) -> Int { (low...high).clamp(reps) }
}

private extension ClosedRange<Int> {
    func clamp(_ value: Int) -> Int { Swift.min(Swift.max(value, lowerBound), upperBound) }
}
