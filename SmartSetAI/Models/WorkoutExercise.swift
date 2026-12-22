import Foundation
import SwiftData

/// An exercise's place in a workout. Lets a workout list an exercise before it has any sets.
/// Each exercise appears at most once per workout.
@Model
final class WorkoutExercise {
    var order: Int
    var exercise: Exercise?
    var session: WorkoutSession?

    init(order: Int) {
        self.order = order
    }

    var sortedSets: [ExerciseSet] {
        (session?.sets ?? [])
            .filter { $0.exercise === exercise }
            .sorted { ($0.order, $0.date) < ($1.order, $1.date) }
    }
}
