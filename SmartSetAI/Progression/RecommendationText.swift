import Foundation

extension Recommendation {
    /// For example "Use 140 lb" or "Next set: stay at 135 lb". Nil when there's no weight.
    func title(unit: WeightUnit, locale: Locale = .current) -> String? {
        guard let weightKg else { return nil }
        let weight = unit.format(kg: weightKg, locale: locale)
        var isSame = false
        // Staying can still mean a small change, to the nearest real dumbbell.
        if case .stay(_, let kg) = reason { isSame = abs(kg - weightKg) < 0.01 }
        if isForNextSet { return "Next set: \(isSame ? "stay at" : "use") \(weight)" }
        return "\(isSame ? "Stay at" : "Use") \(weight)"
    }

    func reasonText(unit: WeightUnit, locale: Locale = .current) -> String {
        func done(_ reps: Int, _ kg: Double) -> String {
            "\(reps) \(reps == 1 ? "rep" : "reps") at \(unit.format(kg: kg, locale: locale))"
        }
        switch reason {
        case .firstTime(let range):
            let times = range.high == 1 ? "once" : "\(range.text) times"
            return "First time: pick a weight you can lift \(times)"
        case .longBreak(let days):
            return "\(days) days since last time → ease back in"
        case .aboveRange(let reps, let kg):
            return "Hit \(done(reps, kg))"
        case .belowRange(let reps, let kg):
            return "Only \(done(reps, kg))"
        case .plateau(let workouts, let kg):
            let weight = unit.format(kg: kg, locale: locale)
            return "No progress in \(workouts) workouts at \(weight) → go lighter, then build up"
        case .stay(let reps, let kg):
            return isForNextSet ? "Did \(done(reps, kg))" : "\(done(reps, kg)) last time"
        }
    }
}
