import Foundation
import SwiftData

/// The next set to do in a workout.
struct NextSet: Identifiable, Equatable {
    let id: PersistentIdentifier
    let exerciseName: String
    /// Counted from 1, within the exercise.
    let number: Int
    let setCount: Int
    let weightKg: Double
    let reps: Int
    /// False while the weight or reps still need entering.
    let canLog: Bool

    /// The first unfinished set, in the workout's order. Nil when there are none.
    /// - Parameter previousSets: What was lifted the last time the exercise was done.
    static func find(
        in workout: WorkoutSession, library: ExerciseLibrary = .bundled,
        previousSets: (WorkoutExercise) throws -> [ExerciseSet]
    ) rethrows -> NextSet? {
        for entry in workout.sortedEntries {
            let sets = entry.sortedSets
            guard let exercise = entry.exercise,
                  let index = sets.firstIndex(where: { !$0.isCompleted }) else { continue }
            let set = sets[index]
            // An unentered weight is stored as 0, so 0 only counts where it's known to be meant.
            // Exercises the user made up aren't in the library, but earlier sets can tell.
            let hasWeight = try set.weightKg > 0
                || library.exercise(named: exercise.name)?.equipment == .bodyOnly
                || sets.contains { $0.isCompleted && $0.weightKg == 0 }
                || previousSets(entry).contains { $0.weightKg == 0 }
            return NextSet(
                id: set.persistentModelID, exerciseName: exercise.name, number: index + 1,
                setCount: sets.count, weightKg: set.weightKg, reps: set.reps,
                canLog: hasWeight && set.reps > 0
            )
        }
        return nil
    }
}
