import Foundation
import SwiftData

@Model
final class Exercise {
    var name: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
    var sets: [ExerciseSet] = []

    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.exercise)
    var entries: [WorkoutExercise] = []

    @Relationship(deleteRule: .cascade, inverse: \SavedWorkoutExercise.exercise)
    var savedItems: [SavedWorkoutExercise] = []

    init(name: String, createdAt: Date = .now) {
        self.name = name
        self.createdAt = createdAt
    }
}
