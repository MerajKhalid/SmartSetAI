import Foundation
import SwiftData

final class SwiftDataWorkoutRepository: WorkoutRepository {
    /// Kept because a context doesn't keep its container alive, and crashes once it's gone.
    private let container: ModelContainer
    private let context: ModelContext
    private let calendar: Calendar

    init(container: ModelContainer, calendar: Calendar = .current) {
        self.container = container
        context = container.mainContext
        self.calendar = calendar
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        try ModelContainer(
            for: Exercise.self, WorkoutSession.self, ExerciseSet.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
        )
    }

    func exercises() throws -> [Exercise] {
        try context.fetch(FetchDescriptor<Exercise>())
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func findOrCreateExercise(named name: String) throws -> Exercise {
        try saving { try exerciseWithoutSaving(named: name) }
    }

    func session(on day: Date) throws -> WorkoutSession? {
        let start = calendar.startOfDay(for: day)
        return try context.fetch(
            FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.date == start })
        ).first
    }

    func sessions() throws -> [WorkoutSession] {
        try context.fetch(
            FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        )
    }

    func addSet(
        exerciseName: String, weightKg: Double, reps: Int, lastRepDifficulty: Int?, date: Date
    ) throws {
        try saving {
            let exercise = try exerciseWithoutSaving(named: exerciseName)
            let session = try sessionWithoutSaving(on: date)
            let set = ExerciseSet(
                weightKg: weightKg, reps: reps, lastRepDifficulty: lastRepDifficulty, date: date
            )
            context.insert(set)
            set.exercise = exercise
            set.session = session
        }
    }

    func deleteSet(id: PersistentIdentifier) throws {
        try saving {
            let matches = FetchDescriptor<ExerciseSet>(
                predicate: #Predicate { $0.persistentModelID == id }
            )
            guard let set = try context.fetch(matches).first else { return }
            if let session = set.session, session.sets.allSatisfy({ $0 === set }) {
                context.delete(session)
            }
            context.delete(set)
        }
    }

    func sets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet] {
        let matches = FetchDescriptor<Exercise>(
            predicate: #Predicate { $0.persistentModelID == id }
        )
        return (try context.fetch(matches).first?.sets ?? []).sorted { $0.date < $1.date }
    }

    // MARK: - Helpers

    /// Saves all of the changes or none, so a failure can't leave half a workout behind.
    private func saving<T>(_ changes: () throws -> T) throws -> T {
        do {
            let result = try changes()
            try context.save()
            return result
        } catch {
            context.rollback()
            throw error
        }
    }

    private func exerciseWithoutSaving(named name: String) throws -> Exercise {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw WorkoutRepositoryError.emptyExerciseName }
        if let existing = try exercises().first(where: {
            $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame
        }) {
            return existing
        }
        let exercise = Exercise(name: trimmed)
        context.insert(exercise)
        return exercise
    }

    private func sessionWithoutSaving(on date: Date) throws -> WorkoutSession {
        if let existing = try session(on: date) { return existing }
        let session = WorkoutSession(date: calendar.startOfDay(for: date))
        context.insert(session)
        return session
    }
}
