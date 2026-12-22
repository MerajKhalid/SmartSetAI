import Foundation
import SwiftData

/// One workout. Workouts with the same name (such as "Push Day") are treated as the same type.
@Model
final class WorkoutSession {
    static let defaultName = "Workout"

    // Properties added after the first version need default values, so that workouts
    // saved by older versions of the app can still be opened.
    var name: String = "Workout"
    /// When the workout started.
    var date: Date
    /// Nil while in progress, and for old workouts saved before the timer existed.
    var endedAt: Date?
    var isActive: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.session)
    var sets: [ExerciseSet] = []

    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.session)
    var entries: [WorkoutExercise] = []

    init(name: String, date: Date, isActive: Bool) {
        self.name = name
        self.date = date
        self.isActive = isActive
    }

    var sortedEntries: [WorkoutExercise] {
        entries.sorted { $0.order < $1.order }
    }

    func isSameType(as otherName: String) -> Bool {
        name.compare(otherName, options: .caseInsensitive) == .orderedSame
    }
}
