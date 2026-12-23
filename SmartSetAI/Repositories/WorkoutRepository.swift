import Foundation
import SwiftData

/// One exercise in a saved workout, as entered by the user.
struct PlannedExercise: Hashable {
    var name: String
    var setCount: Int
}

/// Reported after something is saved.
struct SavedChange: Equatable {
    /// True when a set of the workout in progress was just done, and there are more to do.
    var shouldRest = false
}

/// Everything view models can do with saved workouts. Tests swap in one that can fail.
protocol WorkoutRepository {
    // MARK: Saved workouts

    /// Workouts the user created to reuse, A to Z.
    func savedWorkouts() throws -> [SavedWorkout]
    func savedWorkout(id: PersistentIdentifier) throws -> SavedWorkout?
    /// Creates a saved workout, or replaces the contents of an existing one if `id` is given.
    func saveWorkout(
        id: PersistentIdentifier?, name: String, exercises: [PlannedExercise]
    ) throws
    /// Deletes the plan only. Workouts already done from it stay in history.
    func deleteSavedWorkout(id: PersistentIdentifier) throws

    // MARK: Workouts

    /// All workouts, newest first.
    func workouts() throws -> [WorkoutSession]
    func workout(id: PersistentIdentifier) throws -> WorkoutSession?
    /// The workout in progress, if any.
    func activeWorkout() throws -> WorkoutSession?
    /// Starts a saved workout, with the last weights and reps filled in as sets still to do.
    /// A nil id starts an empty quick workout.
    func startWorkout(
        fromSaved id: PersistentIdentifier?, at date: Date
    ) throws -> PersistentIdentifier
    /// Ends a workout and removes the sets that weren't completed.
    func finishWorkout(id: PersistentIdentifier, at date: Date) throws
    func deleteWorkout(id: PersistentIdentifier) throws

    // MARK: Exercises

    /// All exercises, A to Z.
    func exercises() throws -> [Exercise]
    /// Adds an exercise, creating it if it's new. Does nothing if the workout already has it.
    func addExercise(named name: String, toWorkout id: PersistentIdentifier) throws
    /// Swaps an exercise that hasn't been started for another, in one workout only. Keeps its
    /// position and number of sets, and fills in the new exercise's last weights and reps.
    func swapExercise(inEntry id: PersistentIdentifier, with name: String) throws
    /// Removes an exercise and its sets from one workout.
    func removeEntry(id: PersistentIdentifier) throws

    // MARK: Sets

    /// Adds a set to do, copying the weight and reps of the set above it.
    func addSet(toEntry id: PersistentIdentifier) throws
    func updateSet(
        id: PersistentIdentifier, weightKg: Double, reps: Int, isCompleted: Bool
    ) throws
    /// Fills in a set's reps and form score from a form check, without marking it done.
    func saveFormResult(_ result: FormResult, forSet id: PersistentIdentifier) throws
    func deleteSet(id: PersistentIdentifier) throws
    /// Records a set as done in the workout in progress. Uses the exercise's first unfinished
    /// set, or adds one, and adds the exercise too if the workout doesn't have it.
    func logSet(exerciseNamed name: String, weightKg: Double, reps: Int) throws
    /// An exercise's completed sets across all workouts, oldest first.
    func completedSets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet]
    /// What was lifted last time: from the latest time this saved workout was done with this
    /// exercise, or else from any earlier workout.
    func previousSets(for entry: WorkoutExercise) throws -> [ExerciseSet]
    /// Every earlier time, for suggesting what to do next. Chosen like `previousSets`, so the
    /// suggestion is always based on the "last time" shown.
    func history(for entry: WorkoutExercise) throws -> ExerciseHistory
    /// Every finished time an exercise was done, in any workout.
    func history(forExercise id: PersistentIdentifier) throws -> ExerciseHistory
}

enum WorkoutRepositoryError: LocalizedError {
    case emptyExerciseName
    case emptyWorkoutName
    case duplicateWorkoutName
    case workoutAlreadyActive
    case noActiveWorkout
    case exerciseAlreadyStarted
    case exerciseAlreadyInWorkout
    case notFound

    var errorDescription: String? {
        switch self {
        case .emptyExerciseName: "Please enter an exercise name."
        case .emptyWorkoutName: "Please enter a workout name."
        case .duplicateWorkoutName: "You already have a saved workout with this name."
        case .workoutAlreadyActive: "Finish your current workout before starting another."
        case .noActiveWorkout: "Start a workout first, then log your sets."
        case .exerciseAlreadyStarted: "You've already done a set of this exercise."
        case .exerciseAlreadyInWorkout: "This workout already has that exercise."
        case .notFound: "This item no longer exists."
        }
    }
}
