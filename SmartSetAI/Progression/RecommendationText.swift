import Foundation

extension Recommendation {
    /// For example "Try 140 lb × 6". Nil when there are no numbers to try.
    func title(unit: WeightUnit, locale: Locale = .current) -> String? {
        guard let weightKg else { return nil }
        guard weightKg > 0 else { return "Try \(reps) reps" }
        return "Try \(unit.format(kg: weightKg, locale: locale)) × \(reps)"
    }

    func reasonText(unit: WeightUnit, locale: Locale = .current) -> String {
        func weight(_ kg: Double) -> String { unit.format(kg: kg, locale: locale) }
        func count(_ reps: Int) -> String { reps == 1 ? "1 rep" : "\(reps) reps" }
        switch reason {
        case .firstTime(let range):
            let times = range.high == 1 ? "once" : "\(range.text) times"
            return "First time: pick a weight you can lift \(times)"
        case .longBreak(let days):
            return "\(days) days since last time → ease back in"
        case .aboveRange(let done, let kg, let step):
            return "Hit \(count(done)) at \(weight(kg)) → +\(weight(step))"
        case .belowRange(let done, let kg, let step):
            return "Only \(count(done)) at \(weight(kg)) → −\(weight(step))"
        case .plateau(let workouts, let kg):
            return "No progress in \(workouts) workouts at \(weight(kg)) → go lighter, then build up"
        case .addRep(let done, let kg):
            let last = kg > 0 ? "\(count(done)) at \(weight(kg))" : count(done)
            return "\(last) last time → aim for \(reps)"
        }
    }
}
