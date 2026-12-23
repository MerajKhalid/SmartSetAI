import Foundation
import SwiftData

/// The next set to do in a workout.
struct NextSet: Identifiable, Equatable {
    let id: PersistentIdentifier
    let exerciseName: String
    /// Counted from 1, within the exercise.
    let number: Int
    let setCount: Int
    /// 0 for body weight, or when it hasn't been entered yet.
    let weightKg: Double
    /// 0 when they haven't been entered yet.
    let reps: Int

    /// The first unfinished set, in the workout's order. Nil when there are none.
    static func find(in workout: WorkoutSession) -> NextSet? {
        for entry in workout.sortedEntries {
            let sets = entry.sortedSets
            guard let exercise = entry.exercise,
                  let index = sets.firstIndex(where: { !$0.isCompleted }) else { continue }
            return NextSet(
                id: sets[index].persistentModelID, exerciseName: exercise.name,
                number: index + 1, setCount: sets.count,
                weightKg: sets[index].weightKg, reps: sets[index].reps
            )
        }
        return nil
    }
}
