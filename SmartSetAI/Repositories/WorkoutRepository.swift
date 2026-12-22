import Foundation
import SwiftData

/// Everything view models can do with saved workouts. Tests swap in a fake.
protocol WorkoutRepository {
    /// All exercises, A to Z.
    func exercises() throws -> [Exercise]
    /// Finds an exercise, ignoring case and surrounding spaces, or creates it.
    func findOrCreateExercise(named name: String) throws -> Exercise
    func session(on day: Date) throws -> WorkoutSession?
    /// All sessions, newest first.
    func sessions() throws -> [WorkoutSession]
    /// Saves a set, creating the exercise and that day's session if needed.
    func addSet(
        exerciseName: String, weightKg: Double, reps: Int, lastRepDifficulty: Int?, date: Date
    ) throws
    /// Deletes a set, and its session if that leaves it empty.
    func deleteSet(id: PersistentIdentifier) throws
    /// An exercise's sets, oldest first.
    func sets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet]
}

enum WorkoutRepositoryError: LocalizedError {
    case emptyExerciseName

    var errorDescription: String? {
        "Please enter an exercise name."
    }
}
