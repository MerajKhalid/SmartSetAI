import Foundation
import SwiftData

/// A workout the user created to do again and again, such as "Push Day". This is only the
/// plan; each time it's done is recorded as a `WorkoutSession`.
@Model
final class SavedWorkout {
    var name: String

    @Relationship(deleteRule: .cascade, inverse: \SavedWorkoutExercise.savedWorkout)
    var items: [SavedWorkoutExercise] = []

    /// Deleting the plan keeps the history of doing it.
    @Relationship(deleteRule: .nullify, inverse: \WorkoutSession.savedWorkout)
    var sessions: [WorkoutSession] = []

    init(name: String) {
        self.name = name
    }

    var sortedItems: [SavedWorkoutExercise] {
        items.sorted { $0.order < $1.order }
    }
}

@Model
final class SavedWorkoutExercise {
    var order: Int
    var setCount: Int
    var exercise: Exercise?
    var savedWorkout: SavedWorkout?

    init(order: Int, setCount: Int) {
        self.order = order
        self.setCount = setCount
    }
}
