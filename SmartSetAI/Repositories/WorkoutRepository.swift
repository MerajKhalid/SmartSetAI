import Foundation
import SwiftData

/// Everything view models can do with saved workouts. Tests swap in one that can fail.
protocol WorkoutRepository {
    // MARK: Workouts

    /// All workouts, newest first.
    func workouts() throws -> [WorkoutSession]
    func workout(id: PersistentIdentifier) throws -> WorkoutSession?
    /// The workout in progress, if any.
    func activeWorkout() throws -> WorkoutSession?
    /// Starts a workout. If there's an earlier one with the same name, its exercises are
    /// copied in, with the last weights and reps filled in as sets still to do.
    func startWorkout(named name: String, at date: Date) throws -> PersistentIdentifier
    /// Ends a workout and removes the sets that weren't completed.
    func finishWorkout(id: PersistentIdentifier, at date: Date) throws
    func deleteWorkout(id: PersistentIdentifier) throws

    // MARK: Exercises

    /// All exercises, A to Z.
    func exercises() throws -> [Exercise]
    /// Adds an exercise, creating it if it's new. Does nothing if the workout already has it.
    func addExercise(named name: String, toWorkout id: PersistentIdentifier) throws
    /// Removes an exercise and its sets from one workout.
    func removeEntry(id: PersistentIdentifier) throws

    // MARK: Sets

    /// Adds a set to do, copying the weight and reps of the set above it.
    func addSet(toEntry id: PersistentIdentifier) throws
    func updateSet(
        id: PersistentIdentifier, weightKg: Double, reps: Int,
        lastRepDifficulty: Int?, isCompleted: Bool
    ) throws
    func deleteSet(id: PersistentIdentifier) throws
    /// An exercise's completed sets across all workouts, oldest first.
    func completedSets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet]
    /// What was lifted last time: from the latest earlier workout of the same type that
    /// includes this exercise, or else from any earlier workout.
    func previousSets(for entry: WorkoutExercise) throws -> [ExerciseSet]
}

enum WorkoutRepositoryError: LocalizedError {
    case emptyExerciseName
    case workoutAlreadyActive
    case notFound

    var errorDescription: String? {
        switch self {
        case .emptyExerciseName: "Please enter an exercise name."
        case .workoutAlreadyActive: "Finish your current workout before starting another."
        case .notFound: "This item no longer exists."
        }
    }
}
