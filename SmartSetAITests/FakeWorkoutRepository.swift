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
    func startWorkout(named name: String, at date: Date) throws -> PersistentIdentifier {
        try working().startWorkout(named: name, at: date)
    }
    func finishWorkout(id: PersistentIdentifier, at date: Date) throws {
        try working().finishWorkout(id: id, at: date)
    }
    func deleteWorkout(id: PersistentIdentifier) throws { try working().deleteWorkout(id: id) }
    func exercises() throws -> [Exercise] { try working().exercises() }
    func addExercise(named name: String, toWorkout id: PersistentIdentifier) throws {
        try working().addExercise(named: name, toWorkout: id)
    }
    func removeEntry(id: PersistentIdentifier) throws { try working().removeEntry(id: id) }
    func addSet(toEntry id: PersistentIdentifier) throws { try working().addSet(toEntry: id) }
    func updateSet(
        id: PersistentIdentifier, weightKg: Double, reps: Int,
        lastRepDifficulty: Int?, isCompleted: Bool
    ) throws {
        try working().updateSet(
            id: id, weightKg: weightKg, reps: reps,
            lastRepDifficulty: lastRepDifficulty, isCompleted: isCompleted
        )
    }
    func deleteSet(id: PersistentIdentifier) throws { try working().deleteSet(id: id) }
    func completedSets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet] {
        try working().completedSets(forExercise: id)
    }
    func previousSets(for entry: WorkoutExercise) throws -> [ExerciseSet] {
        try working().previousSets(for: entry)
    }
}

extension WorkoutRepository {
    /// Logs a whole finished workout with completed sets, lasting an hour.
    @MainActor
    @discardableResult
    func logWorkout(
        _ name: String, at date: Date,
        _ exercises: [(name: String, sets: [(kg: Double, reps: Int)])]
    ) throws -> PersistentIdentifier {
        let id = try startWorkout(named: name, at: date)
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
                    lastRepDifficulty: nil, isCompleted: true
                )
            }
        }
        try finishWorkout(id: id, at: date.addingTimeInterval(3600))
        return id
    }
}
