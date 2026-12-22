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

/// The weight to use. Never says how many reps to do.
struct Recommendation: Equatable {
    /// Why, with the numbers behind it, so the advice can always be explained.
    enum Reason: Equatable {
        case firstTime(RepRange)
        case longBreak(days: Int)
        case aboveRange(reps: Int, weightKg: Double)
        case belowRange(reps: Int, weightKg: Double)
        case plateau(workouts: Int, weightKg: Double)
        case stay(reps: Int, weightKg: Double)
    }

    /// Nil the first time, when there's nothing to base a weight on.
    let weightKg: Double?
    /// Sets lighter than this are warm-ups, which the suggestion isn't for.
    let warmUpBelowKg: Double
    let reason: Reason
    /// True when it's based on a set just done, rather than on earlier workouts.
    var isForNextSet = false
}

/// Suggests the next weight with double progression: do more reps at the same weight, then add
/// weight and build the reps up again. Plain math, so the same history always gives the same
/// advice.
struct ProgressionEngine {
    static let longBreakDays = 21
    static let plateauWorkouts = 3
    private static let lighterFactor = 0.9

    let range: RepRange
    /// Weights change by a round number in this unit.
    let unit: WeightUnit
    /// For dumbbells, which only come in whole steps: 12 lb goes to 15 lb rather than 17 lb.
    var roundsToStep = false
    var calendar = Calendar.current

    /// What to start with today. Nil when the exercise was done without any added weight.
    func recommend(from history: ExerciseHistory, on today: Date) -> Recommendation? {
        guard let latest = history.workouts.first, let last = decidingSet(latest) else {
            return Recommendation(weightKg: nil, warmUpBelowKg: 0, reason: .firstTime(range))
        }
        guard last.weightKg > 0 else { return nil }
        func suggest(_ weightKg: Double, _ reason: Recommendation.Reason) -> Recommendation {
            Recommendation(
                weightKg: weightKg, warmUpBelowKg: warmUpLimit(heaviestKg: last.weightKg),
                reason: reason
            )
        }

        let days = daysBetween(max(latest.date, history.lastDone ?? latest.date), today)
        if days >= Self.longBreakDays {
            return suggest(muchLighter(last.weightKg) ?? last.weightKg, .longBreak(days: days))
        }
        let change = change(after: last)
        if case .stay = change.reason, isPlateau(history.workouts),
           let lighter = muchLighter(last.weightKg) {
            return suggest(
                lighter, .plateau(workouts: Self.plateauWorkouts, weightKg: last.weightKg)
            )
        }
        return suggest(change.weightKg, change.reason)
    }

    /// What to use for the next set, going by the sets done so far today. Until a set that isn't
    /// a warm-up is done, that's still the starting suggestion.
    func recommend(
        after done: [PastSet], startingWith start: Recommendation?
    ) -> Recommendation? {
        var result = start
        let warmUpBelowKg = start?.warmUpBelowKg ?? 0
        var ignoredBelowKg = warmUpBelowKg
        for set in done where set.weightKg > 0 && shown(set.weightKg) >= shown(ignoredBelowKg) {
            let change = change(after: set)
            // After a real set, a lighter one is a drop set, unless going lighter was suggested.
            ignoredBelowKg = min(set.weightKg, change.weightKg)
            result = Recommendation(
                weightKg: change.weightKg, warmUpBelowKg: min(warmUpBelowKg, change.weightKg),
                reason: change.reason, isForNextSet: true
            )
        }
        return result
    }

    // MARK: - Helpers

    private var step: Double { unit == .lb ? 5 : 2.5 }

    /// One step heavier or lighter if the reps left the range, or else the same weight.
    private func change(after set: PastSet) -> (weightKg: Double, reason: Recommendation.Reason) {
        let current = shown(set.weightKg)
        // The tiny amounts stop a whole number of steps from being rounded the wrong way.
        if set.reps > range.high {
            let heavier = roundsToStep
                ? ((current / step + 1e-6).rounded(.down) + 1) * step : current + step
            return (unit.toKg(heavier), .aboveRange(reps: set.reps, weightKg: set.weightKg))
        }
        if set.reps < range.low {
            let lighter = roundsToStep
                ? ((current / step - 1e-6).rounded(.up) - 1) * step : current - step
            if lighter > 0 {
                return (unit.toKg(lighter), .belowRange(reps: set.reps, weightKg: set.weightKg))
            }
        } else if roundsToStep {
            // Moves a weight that isn't a real dumbbell to the nearest one that is.
            let nearest = (current / step).rounded() * step
            if nearest > 0, nearest != current {
                return (unit.toKg(nearest), .stay(reps: set.reps, weightKg: set.weightKg))
            }
        }
        return (set.weightKg, .stay(reps: set.reps, weightKg: set.weightKg))
    }

    /// The first set at the heaviest weight: past the warm-ups, but before getting tired.
    private func decidingSet(_ workout: PastWorkout) -> PastSet? {
        let heaviest = workout.sets.map(\.weightKg).max()
        return workout.sets.first { $0.weightKg == heaviest }
    }

    /// Weights often go up a step or two between sets, so only a set well below the heaviest
    /// is a warm-up: under three quarters of it, and more than two steps lighter.
    private func warmUpLimit(heaviestKg: Double) -> Double {
        let heaviest = shown(heaviestKg)
        return unit.toKg(max(0, min(heaviest * 0.75, heaviest - 2 * step)))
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
