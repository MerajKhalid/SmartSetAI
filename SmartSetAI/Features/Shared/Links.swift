import SwiftData

/// Identifies the exercise to open on the detail screen.
struct ExerciseLink: Hashable {
    let id: PersistentIdentifier
    let name: String
}

/// Identifies the workout in progress or in history to open.
struct WorkoutLink: Hashable {
    let id: PersistentIdentifier
}

/// Identifies the saved workout to open.
struct SavedWorkoutLink: Hashable {
    let id: PersistentIdentifier
}
