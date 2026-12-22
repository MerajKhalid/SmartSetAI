import Foundation
import SwiftData

final class SwiftDataWorkoutRepository: WorkoutRepository {
    /// Kept because a context doesn't keep its container alive, and crashes once it's gone.
    private let container: ModelContainer
    private let context: ModelContext

    init(container: ModelContainer) {
        self.container = container
        context = container.mainContext
    }

    /// - Parameter url: Where to store the data. Nil uses the app's normal location.
    static func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let configuration = url.map { ModelConfiguration(url: $0) }
            ?? ModelConfiguration(isStoredInMemoryOnly: inMemory)
        let container = try ModelContainer(
            for: Exercise.self, WorkoutSession.self, WorkoutExercise.self, ExerciseSet.self,
            configurations: configuration
        )
        try addMissingEntries(in: container.mainContext)
        return container
    }

    /// Workouts saved by the first version have sets but no list of exercises. Builds it.
    private static func addMissingEntries(in context: ModelContext) throws {
        let withoutEntries = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.entries.isEmpty }
        )
        for session in try context.fetch(withoutEntries) {
            var added: [Exercise] = []
            for set in session.sets.sorted(by: { $0.date < $1.date }) {
                guard let exercise = set.exercise, !added.contains(where: { $0 === exercise })
                else { continue }
                insertEntry(for: exercise, in: session, order: added.count, context: context)
                added.append(exercise)
            }
        }
        if context.hasChanges { try context.save() }
    }

    // MARK: - Workouts

    func workouts() throws -> [WorkoutSession] {
        try context.fetch(
            FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        )
    }

    func workout(id: PersistentIdentifier) throws -> WorkoutSession? {
        try context.fetch(
            FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.persistentModelID == id })
        ).first
    }

    func activeWorkout() throws -> WorkoutSession? {
        try context.fetch(
            FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.isActive })
        ).first
    }

    func startWorkout(named name: String, at date: Date) throws -> PersistentIdentifier {
        guard try activeWorkout() == nil else { throw WorkoutRepositoryError.workoutAlreadyActive }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? WorkoutSession.defaultName : trimmed

        let session = try saving {
            let template = try workouts().first { $0.isSameType(as: finalName) }
            let session = WorkoutSession(name: finalName, date: date, isActive: true)
            context.insert(session)
            for (order, entry) in (template?.sortedEntries ?? []).enumerated() {
                guard let exercise = entry.exercise else { continue }
                try insertEntryWithPlannedSets(for: exercise, in: session, order: order)
            }
            return session
        }
        // Read after saving, because SwiftData replaces a new object's temporary id then.
        return session.persistentModelID
    }

    func finishWorkout(id: PersistentIdentifier, at date: Date) throws {
        try saving {
            let session = try found(workout(id: id))
            for set in session.sets where !set.isCompleted {
                context.delete(set)
            }
            session.endedAt = date
            session.isActive = false
        }
    }

    func deleteWorkout(id: PersistentIdentifier) throws {
        try saving {
            if let session = try workout(id: id) { context.delete(session) }
        }
    }

    // MARK: - Exercises

    func exercises() throws -> [Exercise] {
        try context.fetch(FetchDescriptor<Exercise>())
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func addExercise(named name: String, toWorkout id: PersistentIdentifier) throws {
        try saving {
            let session = try found(workout(id: id))
            let exercise = try findOrInsertExercise(named: name)
            guard !session.entries.contains(where: { $0.exercise === exercise }) else { return }
            let order = (session.entries.map(\.order).max() ?? -1) + 1
            try insertEntryWithPlannedSets(for: exercise, in: session, order: order)
        }
    }

    func removeEntry(id: PersistentIdentifier) throws {
        try saving {
            guard let entry = try entry(id: id) else { return }
            entry.sortedSets.forEach(context.delete)
            context.delete(entry)
        }
    }

    // MARK: - Sets

    func addSet(toEntry id: PersistentIdentifier) throws {
        try saving {
            let entry = try found(entry(id: id))
            let above = entry.sortedSets.last
            insertPlannedSet(
                weightKg: above?.weightKg ?? 0, reps: above?.reps ?? 0,
                order: (above?.order ?? -1) + 1, exercise: entry.exercise, session: entry.session
            )
        }
    }

    func updateSet(
        id: PersistentIdentifier, weightKg: Double, reps: Int,
        lastRepDifficulty: Int?, isCompleted: Bool
    ) throws {
        try saving {
            let set = try found(set(id: id))
            set.weightKg = weightKg
            set.reps = reps
            set.lastRepDifficulty = lastRepDifficulty
            set.isCompleted = isCompleted
        }
    }

    func deleteSet(id: PersistentIdentifier) throws {
        try saving {
            if let set = try set(id: id) { context.delete(set) }
        }
    }

    func completedSets(forExercise id: PersistentIdentifier) throws -> [ExerciseSet] {
        let matches = FetchDescriptor<Exercise>(
            predicate: #Predicate { $0.persistentModelID == id }
        )
        return (try context.fetch(matches).first?.sets ?? [])
            .filter(\.isCompleted)
            .sorted {
                ($0.session?.date ?? $0.date, $0.order, $0.date)
                    < ($1.session?.date ?? $1.date, $1.order, $1.date)
            }
    }

    func previousSets(for entry: WorkoutExercise) throws -> [ExerciseSet] {
        guard let exercise = entry.exercise, let session = entry.session else { return [] }
        return try previousSets(of: exercise, before: session)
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

    private func found<T>(_ item: T?) throws -> T {
        guard let item else { throw WorkoutRepositoryError.notFound }
        return item
    }

    private func entry(id: PersistentIdentifier) throws -> WorkoutExercise? {
        try context.fetch(
            FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.persistentModelID == id })
        ).first
    }

    private func set(id: PersistentIdentifier) throws -> ExerciseSet? {
        try context.fetch(
            FetchDescriptor<ExerciseSet>(predicate: #Predicate { $0.persistentModelID == id })
        ).first
    }

    private func previousSets(
        of exercise: Exercise, before session: WorkoutSession
    ) throws -> [ExerciseSet] {
        let earlier = try workouts().filter { $0 !== session && $0.date < session.date }
        let sameTypeFirst = earlier.filter { $0.isSameType(as: session.name) } + earlier
        for workout in sameTypeFirst {
            let sets = workout.entries.first { $0.exercise === exercise }?
                .sortedSets.filter(\.isCompleted) ?? []
            if !sets.isEmpty { return sets }
        }
        return []
    }

    private func findOrInsertExercise(named name: String) throws -> Exercise {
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

    private static func insertEntry(
        for exercise: Exercise, in session: WorkoutSession, order: Int, context: ModelContext
    ) {
        let entry = WorkoutExercise(order: order)
        context.insert(entry)
        entry.exercise = exercise
        entry.session = session
    }

    /// Fills in last time's sets, or one blank set for an exercise that's never been done.
    private func insertEntryWithPlannedSets(
        for exercise: Exercise, in session: WorkoutSession, order: Int
    ) throws {
        let previous = try previousSets(of: exercise, before: session)
            .map { (weightKg: $0.weightKg, reps: $0.reps) }
        Self.insertEntry(for: exercise, in: session, order: order, context: context)
        let planned = previous.isEmpty ? [(weightKg: 0, reps: 0)] : previous
        for (index, set) in planned.enumerated() {
            insertPlannedSet(
                weightKg: set.weightKg, reps: set.reps, order: index,
                exercise: exercise, session: session
            )
        }
    }

    private func insertPlannedSet(
        weightKg: Double, reps: Int, order: Int, exercise: Exercise?, session: WorkoutSession?
    ) {
        let set = ExerciseSet(weightKg: weightKg, reps: reps, order: order, isCompleted: false)
        context.insert(set)
        set.exercise = exercise
        set.session = session
    }
}
