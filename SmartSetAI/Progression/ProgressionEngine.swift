import Foundation

struct PastSet: Equatable {
    let weightKg: Double
    let reps: Int
}

/// What was done of one exercise in one earlier workout. Only completed sets, in order.
struct PastWorkout: Equatable {
    let date: Date
    let sets: [PastSet]
}

struct ExerciseHistory: Equatable {
    /// Newest first.
    var workouts: [PastWorkout] = []
    /// When the exercise was last done in any workout, which can be later than `workouts`,
    /// because those may come from a single saved workout.
    var lastDone: Date?
}

struct Recommendation: Equatable {
    /// Why, with the numbers behind it, so the advice can always be explained.
    enum Reason: Equatable {
        case firstTime(RepRange)
        case longBreak(days: Int)
        case aboveRange(reps: Int, weightKg: Double, stepKg: Double)
        case belowRange(reps: Int, weightKg: Double, stepKg: Double)
        case plateau(workouts: Int, weightKg: Double)
        case addRep(reps: Int, weightKg: Double)
    }

    /// Nil the first time, when there's nothing to base a weight on.
    let weightKg: Double?
    let reps: Int
    /// The heaviest weight last time.
    let previousWeightKg: Double?
    let reason: Reason
}

/// Suggests the next weight and reps with double progression: add reps at the same weight, then
/// add weight and start again from fewer reps. Plain math, so the same history always gives the
/// same advice.
struct ProgressionEngine {
    static let longBreakDays = 21
    static let plateauWorkouts = 3
    private static let lighterFactor = 0.9

    let range: RepRange
    /// Weights change by a round number in this unit.
    let unit: WeightUnit
    var calendar = Calendar.current

    func recommend(from history: ExerciseHistory, on today: Date) -> Recommendation {
        guard let latest = history.workouts.first, let last = decidingSet(latest) else {
            return Recommendation(
                weightKg: nil, reps: range.low, previousWeightKg: nil, reason: .firstTime(range)
            )
        }
        func suggest(_ weightKg: Double, _ reps: Int, _ reason: Recommendation.Reason) -> Recommendation {
            Recommendation(
                weightKg: weightKg, reps: reps, previousWeightKg: last.weightKg, reason: reason
            )
        }
        let addRep = suggest(
            last.weightKg, last.reps + 1, .addRep(reps: last.reps, weightKg: last.weightKg)
        )
        let hasWeight = last.weightKg > 0

        let days = daysBetween(max(latest.date, history.lastDone ?? latest.date), today)
        if days >= Self.longBreakDays {
            return suggest(
                muchLighter(last.weightKg) ?? last.weightKg,
                hasWeight ? range.clamp(last.reps) : last.reps, .longBreak(days: days)
            )
        }
        guard hasWeight else { return addRep }

        let stepKg = unit.toKg(step)
        if last.reps > range.high {
            return suggest(
                unit.toKg(shown(last.weightKg) + step), range.low,
                .aboveRange(reps: last.reps, weightKg: last.weightKg, stepKg: stepKg)
            )
        }
        if last.reps < range.low {
            let lighter = shown(last.weightKg) - step
            guard lighter > 0 else { return addRep }
            return suggest(
                unit.toKg(lighter), range.low,
                .belowRange(reps: last.reps, weightKg: last.weightKg, stepKg: stepKg)
            )
        }
        if isPlateau(history.workouts), let lighter = muchLighter(last.weightKg) {
            return suggest(
                lighter, range.clamp(last.reps),
                .plateau(workouts: Self.plateauWorkouts, weightKg: last.weightKg)
            )
        }
        return addRep
    }

    // MARK: - Helpers

    private var step: Double { unit == .lb ? 5 : 2.5 }

    /// The first set at the heaviest weight: past the warm-ups, but before getting tired.
    private func decidingSet(_ workout: PastWorkout) -> PastSet? {
        let heaviest = workout.sets.map(\.weightKg).max()
        return workout.sets.first { $0.weightKg == heaviest }
    }

    private func isPlateau(_ workouts: [PastWorkout]) -> Bool {
        let recent = workouts.prefix(Self.plateauWorkouts).compactMap(decidingSet)
        guard recent.count == Self.plateauWorkouts, let oldest = recent.last else { return false }
        return recent.allSatisfy {
            shown($0.weightKg) == shown(oldest.weightKg) && $0.reps <= oldest.reps
        }
    }

    /// The weight as seen on screen, without the tiny errors from converting to kilograms.
    private func shown(_ kg: Double) -> Double {
        (unit.fromKg(kg) * 100).rounded() / 100
    }

    /// About 10% less, rounded down to a whole step. Nil if that leaves nothing to lift.
    private func muchLighter(_ kg: Double) -> Double? {
        // The tiny addition stops 45 / 5 from being rounded down to 8.
        let steps = (shown(kg) * Self.lighterFactor / step + 1e-6).rounded(.down)
        return steps > 0 ? unit.toKg(steps * step) : nil
    }

    private func daysBetween(_ start: Date, _ end: Date) -> Int {
        calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)
        ).day ?? 0
    }
}
