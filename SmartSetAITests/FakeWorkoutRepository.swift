import Foundation
import SwiftData
@testable import SmartSetAI

struct FakeError: LocalizedError {
    var errorDescription: String? { "Fake failure" }
}

/// Real storage logic, kept in memory, that can be told to fail. Set `shouldFail` to test
/// error handling.
@MainActor
final class FakeWorkoutRepository: WorkoutRepository {
    var shouldFail = false
    private let storage: SwiftDataWorkoutRepository

    init() throws {
        storage = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
    }

    private func working() throws -> SwiftDataWorkoutRepository {
        if shouldFail { throw FakeError() }
        return storage
    }

    func workouts() throws -> [WorkoutSession] { try working().workouts() }
    func workout(id: PersistentIdentifier) throws -> WorkoutSession? {
        try working().workout(id: id)
    }
    func activeWorkout() throws -> WorkoutSession? { try working().activeWorkout() }
    func startWorkout(
        fromSaved id: PersistentIdentifier?, at date: Date
    ) throws -> PersistentIdentifier {
        try working().startWorkout(fromSaved: id, at: date)
    }
    func savedWorkouts() throws -> [SavedWorkout] { try working().savedWorkouts() }
    func savedWorkout(id: PersistentIdentifier) throws -> SavedWorkout? {
        try working().savedWorkout(id: id)
    }
    func saveWorkout(
        id: PersistentIdentifier?, name: String, exercises: [PlannedExercise]
    ) throws {
        try working().saveWorkout(id: id, name: name, exercises: exercises)
    }
    func deleteSavedWorkout(id: PersistentIdentifier) throws {
        try working().deleteSavedWorkout(id: id)
    }
    func finishWorkout(id: PersistentIdentifier, at date: Date) throws {
        try working().finishWorkout(id: id, at: date)
    }
    func deleteWorkout(id: PersistentIdentifier) throws { try working().deleteWorkout(id: id) }
    func exercises() throws -> [Exercise] { try working().exercises() }
    func addExercise(named name: String, toWorkout id: PersistentIdentifier) throws {
        try working().addExercise(named: name, toWorkout: id)
    }
    func swapExercise(inEntry id: PersistentIdentifier, with name: String) throws {
        try working().swapExercise(inEntry: id, with: name)
    }
    func removeEntry(id: PersistentIdentifier) throws { try working().removeEntry(id: id) }
    func addSet(toEntry id: PersistentIdentifier) throws { try working().addSet(toEntry: id) }
    func updateSet(
        id: PersistentIdentifier, weightKg: Double, reps: Int, isCompleted: Bool
    ) throws {
        try working().updateSet(
            id: id, weightKg: weightKg, reps: reps, isCompleted: isCompleted
        )
    }
    func saveFormResult(_ result: FormResult, forSet id: PersistentIdentifier) throws {
        try working().saveFormResult(result, forSet: id)
    }
    func deleteSet(id: PersistentIdentifier) throws { try working().deleteSet(id: id) }
    func completedSets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet] {
        try working().completedSets(forExercise: id)
    }
    func previousSets(for entry: WorkoutExercise) throws -> [ExerciseSet] {
        try working().previousSets(for: entry)
    }
    func history(for entry: WorkoutExercise) throws -> ExerciseHistory {
        try working().history(for: entry)
    }
    func history(forExercise id: PersistentIdentifier) throws -> ExerciseHistory {
        try working().history(forExercise: id)
    }
    func logSet(exerciseNamed name: String, weightKg: Double, reps: Int) throws {
        try working().logSet(exerciseNamed: name, weightKg: weightKg, reps: reps)
    }
}

extension WorkoutRepository {
    /// Creates a saved workout and returns its id.
    @MainActor
    @discardableResult
    func createSaved(
        _ name: String, _ exercises: [(name: String, setCount: Int)]
    ) throws -> PersistentIdentifier {
        try saveWorkout(
            id: nil, name: name,
            exercises: exercises.map { PlannedExercise(name: $0.name, setCount: $0.setCount) }
        )
        return try savedWorkouts().first { $0.name == name }!.persistentModelID
    }

    /// Logs a whole finished workout with completed sets, lasting an hour.
    @MainActor
    @discardableResult
    func logWorkout(
        from saved: PersistentIdentifier? = nil, at date: Date,
        _ exercises: [(name: String, sets: [(kg: Double, reps: Int)])]
    ) throws -> PersistentIdentifier {
        let id = try startWorkout(fromSaved: saved, at: date)
        for exercise in exercises {
            try addExercise(named: exercise.name, toWorkout: id)
            let entry = try workout(id: id)!.sortedEntries
                .first { $0.exercise?.name == exercise.name }!
            while entry.sortedSets.count < exercise.sets.count {
                try addSet(toEntry: entry.persistentModelID)
            }
            for (saved, set) in zip(entry.sortedSets, exercise.sets) {
                try updateSet(
                    id: saved.persistentModelID, weightKg: set.kg, reps: set.reps,
                    isCompleted: true
                )
            }
        }
        try finishWorkout(id: id, at: date.addingTimeInterval(3600))
        return id
    }
}
