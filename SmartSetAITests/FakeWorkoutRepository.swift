import Foundation
import SwiftData
@testable import SmartSetAI

struct FakeError: LocalizedError {
    var errorDescription: String? { "Fake failure" }
}

/// A simple stand-in for real storage. Set `shouldFail` to test error handling.
@MainActor
final class FakeWorkoutRepository: WorkoutRepository {
    var shouldFail = false
    private(set) var storedExercises: [Exercise] = []
    private(set) var storedSets: [ExerciseSet] = []
    private var storedSessions: [WorkoutSession] = []

    private func check() throws {
        if shouldFail { throw FakeError() }
    }

    func exercises() throws -> [Exercise] {
        try check()
        return storedExercises
    }

    func findOrCreateExercise(named name: String) throws -> Exercise {
        try check()
        if let existing = storedExercises.first(where: { $0.name == name }) { return existing }
        let exercise = Exercise(name: name)
        storedExercises.append(exercise)
        return exercise
    }

    func session(on day: Date) throws -> WorkoutSession? {
        try check()
        return storedSessions.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    func sessions() throws -> [WorkoutSession] {
        try check()
        return storedSessions.sorted { $0.date > $1.date }
    }

    func addSet(
        exerciseName: String, weightKg: Double, reps: Int, lastRepDifficulty: Int?, date: Date
    ) throws {
        let exercise = try findOrCreateExercise(named: exerciseName)
        let session: WorkoutSession
        if let existing = try self.session(on: date) {
            session = existing
        } else {
            session = WorkoutSession(date: Calendar.current.startOfDay(for: date))
            storedSessions.append(session)
        }
        let set = ExerciseSet(
            weightKg: weightKg, reps: reps, lastRepDifficulty: lastRepDifficulty, date: date
        )
        set.exercise = exercise
        session.sets.append(set)
        storedSets.append(set)
    }

    func deleteSet(id: PersistentIdentifier) throws {
        try check()
        storedSets.removeAll { $0.persistentModelID == id }
        for session in storedSessions {
            session.sets.removeAll { $0.persistentModelID == id }
        }
        storedSessions.removeAll { $0.sets.isEmpty }
    }

    func sets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet] {
        try check()
        return storedSets
            .filter { $0.exercise?.persistentModelID == id }
            .sorted { $0.date < $1.date }
    }
}
