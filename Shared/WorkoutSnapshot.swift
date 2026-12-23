import Foundation

/// Everything the watch shows. The iPhone sends a new one after each change, and the watch never
/// changes it by itself, so the two can't disagree. Weights are in kilograms.
struct WorkoutSnapshot: Codable, Equatable {
    struct SetItem: Codable, Equatable, Identifiable {
        let id: String
        var weightKg: Double
        var reps: Int
        var isCompleted: Bool
    }

    struct ExerciseItem: Codable, Equatable, Identifiable {
        let id: String
        let name: String
        var sets: [SetItem]
    }

    struct Workout: Codable, Equatable {
        let id: String
        let name: String
        let startedAt: Date
        var exercises: [ExerciseItem]
    }

    struct Finished: Codable, Equatable {
        let id: String
        let endedAt: Date
    }

    /// The workout in progress, if any.
    var workout: Workout?
    /// Lets the watch tell a finished workout, which it saves to Apple Health, from a deleted one.
    var recentlyFinished: [Finished]
    var unit: WeightUnit
    /// Nil when not resting.
    var rest: ClosedRange<Date>?
    /// Sets from the watch that the iPhone has dealt with.
    var handled: [UUID]
    /// Messages can arrive in the wrong order, so the watch ignores ones older than it has.
    var sentAt: Date
}

/// A set done on the watch.
struct SetDone: Codable, Equatable, Identifiable {
    let id: UUID
    let setID: String
    let weightKg: Double
    let reps: Int
    let date: Date
}

/// The names used for data sent between the iPhone and the watch.
nonisolated enum SyncKey {
    static let snapshot = "snapshot"
    static let setDone = "setDone"
}
