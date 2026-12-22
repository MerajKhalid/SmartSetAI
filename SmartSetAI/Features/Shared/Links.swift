import SwiftData

/// Identifies the exercise to open on the detail screen.
struct ExerciseLink: Hashable {
    let id: PersistentIdentifier
    let name: String
}

/// Identifies the workout to open.
struct WorkoutLink: Hashable {
    let id: PersistentIdentifier
}
