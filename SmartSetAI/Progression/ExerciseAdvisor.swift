import Foundation

/// Sets up the progression engine for an exercise. Shared by the workout screen and the coach,
/// so they can't give different advice.
struct ExerciseAdvisor {
    let range: RepRange
    let unit: WeightUnit
    var library = ExerciseLibrary.bundled

    func engine(for name: String) -> ProgressionEngine {
        ProgressionEngine(
            range: range, unit: unit,
            kind: LoadKind(name: name, equipment: library.exercise(named: name)?.equipment)
        )
    }

    /// What to start with, before any sets are done. Nil when no weight is needed.
    func startingRecommendation(
        for name: String, from history: ExerciseHistory, on date: Date
    ) -> Recommendation? {
        // "Pick a weight" makes no sense for push-ups.
        if history.workouts.isEmpty, library.exercise(named: name)?.equipment == .bodyOnly {
            return nil
        }
        return engine(for: name).recommend(from: history, on: date)
    }
}
