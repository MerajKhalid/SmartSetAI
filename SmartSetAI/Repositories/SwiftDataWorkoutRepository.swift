import Foundation
import SwiftData

final class SwiftDataWorkoutRepository: WorkoutRepository {
    /// Kept because a context doesn't keep its container alive, and crashes once it's gone.
    private let container: ModelContainer
    private let context: ModelContext
    /// Called after every save, whichever screen or coach action caused it.
    var onChange: ((SavedChange) -> Void)?
    /// What the save under way will report.
    private var change = SavedChange()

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
            SavedWorkout.self, SavedWorkoutExercise.self,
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

    // MARK: - Saved workouts

    func savedWorkouts() throws -> [SavedWorkout] {
        try context.fetch(FetchDescriptor<SavedWorkout>())
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func savedWorkout(id: PersistentIdentifier) throws -> SavedWorkout? {
        try context.fetch(
            FetchDescriptor<SavedWorkout>(predicate: #Predicate { $0.persistentModelID == id })
        ).first
    }

    func saveWorkout(
        id: PersistentIdentifier?, name: String, exercises: [PlannedExercise]
    ) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw WorkoutRepositoryError.emptyWorkoutName }
        let isTaken = try savedWorkouts().contains {
            $0.persistentModelID != id
                && $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame
        }
        guard !isTaken else { throw WorkoutRepositoryError.duplicateWorkoutName }

        try saving {
            let saved: SavedWorkout
            if let id {
                saved = try found(savedWorkout(id: id))
                saved.name = trimmed
                saved.items.forEach(context.delete)
            } else {
                saved = SavedWorkout(name: trimmed)
                context.insert(saved)
            }
            for (order, planned) in exercises.enumerated() {
                let exercise = try findOrInsertExercise(named: planned.name)
                let item = SavedWorkoutExercise(order: order, setCount: max(1, planned.setCount))
                context.insert(item)
                item.exercise = exercise
                item.savedWorkout = saved
            }
        }
    }

    func deleteSavedWorkout(id: PersistentIdentifier) throws {
        try saving {
            if let saved = try savedWorkout(id: id) { context.delete(saved) }
        }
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

    func startWorkout(
        fromSaved id: PersistentIdentifier?, at date: Date
    ) throws -> PersistentIdentifier {
        guard try activeWorkout() == nil else { throw WorkoutRepositoryError.workoutAlreadyActive }

        let session = try saving {
            let saved = try id.map { try found(savedWorkout(id: $0)) }
            let session = WorkoutSession(
                name: saved?.name ?? WorkoutSession.quickWorkoutName, date: date, isActive: true
            )
            context.insert(session)
            session.savedWorkout = saved
            for (order, item) in (saved?.sortedItems ?? []).enumerated() {
                guard let exercise = item.exercise else { continue }
                try insertEntryWithPlannedSets(
                    for: exercise, in: session, order: order, setCount: item.setCount
                )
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

    func swapExercise(inEntry id: PersistentIdentifier, with name: String) throws {
        try saving {
            let entry = try found(entry(id: id))
            let session = try found(entry.session)
            let sets = entry.sortedSets
            guard !sets.contains(where: \.isCompleted) else {
                throw WorkoutRepositoryError.exerciseAlreadyStarted
            }
            let exercise = try findOrInsertExercise(named: name)
            guard !session.entries.contains(where: { $0.exercise === exercise }) else {
                throw WorkoutRepositoryError.exerciseAlreadyInWorkout
            }
            let order = entry.order
            sets.forEach(context.delete)
            context.delete(entry)
            try insertEntryWithPlannedSets(
                for: exercise, in: session, order: order, setCount: sets.count
            )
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
        id: PersistentIdentifier, weightKg: Double, reps: Int, isCompleted: Bool
    ) throws {
        try saving {
            let set = try found(set(id: id))
            let isNewlyDone = isCompleted && !set.isCompleted
            set.weightKg = weightKg
            set.reps = reps
            set.isCompleted = isCompleted
            if isNewlyDone { noteSetDone(in: set.session) }
        }
    }

    func saveFormResult(_ result: FormResult, forSet id: PersistentIdentifier) throws {
        try saving {
            let set = try found(set(id: id))
            set.reps = result.reps
            set.formScore = result.score
            set.shallowReps = result.shallowReps
            set.cavedReps = result.cavedReps
        }
    }

    func deleteSet(id: PersistentIdentifier) throws {
        try saving {
            if let set = try set(id: id) { context.delete(set) }
        }
    }

    func logSet(exerciseNamed name: String, weightKg: Double, reps: Int) throws {
        try saving {
            guard let session = try activeWorkout() else {
                throw WorkoutRepositoryError.noActiveWorkout
            }
            let exercise = try findOrInsertExercise(named: name)
            if !session.entries.contains(where: { $0.exercise === exercise }) {
                let order = (session.entries.map(\.order).max() ?? -1) + 1
                // One set rather than as many as last time, as only one is being logged.
                try insertEntryWithPlannedSets(for: exercise, in: session, order: order, setCount: 1)
            }
            let sets = session.entries.first { $0.exercise === exercise }?.sortedSets ?? []
            let set: ExerciseSet
            if let planned = sets.first(where: { !$0.isCompleted }) {
                set = planned
            } else {
                set = insertPlannedSet(
                    weightKg: weightKg, reps: reps, order: (sets.last?.order ?? -1) + 1,
                    exercise: exercise, session: session
                )
            }
            set.weightKg = weightKg
            set.reps = reps
            set.isCompleted = true
            noteSetDone(in: session)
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

    func history(for entry: WorkoutExercise) throws -> ExerciseHistory {
        guard let exercise = entry.exercise, let session = entry.session else {
            return ExerciseHistory()
        }
        let earlier = try earlierWorkouts(with: exercise, before: session)
        return ExerciseHistory(
            workouts: samePlanOrAll(earlier, as: session).map { Self.pastWorkout($0) },
            lastDone: earlier.first?.workout.date
        )
    }

    func history(forExercise id: PersistentIdentifier) throws -> ExerciseHistory {
        guard let exercise = try exercises().first(where: { $0.persistentModelID == id }) else {
            return ExerciseHistory()
        }
        let finished = try finishedSets(of: exercise, in: workouts().filter { !$0.isActive })
        return ExerciseHistory(
            workouts: finished.map { Self.pastWorkout($0) }, lastDone: finished.first?.workout.date
        )
    }

    // MARK: - Helpers

    private typealias EarlierWorkout = (workout: WorkoutSession, sets: [ExerciseSet])

    /// Saves all of the changes or none, so a failure can't leave half a workout behind.
    private func saving<T>(_ changes: () throws -> T) throws -> T {
        change = SavedChange()
        let result: T
        do {
            result = try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        onChange?(change)
        return result
    }

    private func noteSetDone(in session: WorkoutSession?) {
        guard let session, session.isActive else { return }
        change.shouldRest = session.sets.contains { !$0.isCompleted }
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
        let earlier = try earlierWorkouts(with: exercise, before: session)
        return samePlanOrAll(earlier, as: session).first?.sets ?? []
    }

    /// Earlier workouts where the exercise was done, with its completed sets, newest first.
    private func earlierWorkouts(
        with exercise: Exercise, before session: WorkoutSession
    ) throws -> [EarlierWorkout] {
        try finishedSets(
            of: exercise, in: workouts().filter { $0 !== session && $0.date < session.date }
        )
    }

    private func finishedSets(
        of exercise: Exercise, in workouts: [WorkoutSession]
    ) -> [EarlierWorkout] {
        workouts.compactMap { workout in
            let sets = workout.entries.first { $0.exercise === exercise }?
                .sortedSets.filter(\.isCompleted) ?? []
            return sets.isEmpty ? nil : (workout, sets)
        }
    }

    private static func pastWorkout(_ earlier: EarlierWorkout) -> PastWorkout {
        PastWorkout(
            date: earlier.workout.date,
            sets: earlier.sets.map { PastSet(weightKg: $0.weightKg, reps: $0.reps) }
        )
    }

    /// Only the times the same saved workout was done, or all of them if there are none.
    private func samePlanOrAll(
        _ earlier: [EarlierWorkout], as session: WorkoutSession
    ) -> [EarlierWorkout] {
        guard let saved = session.savedWorkout else { return earlier }
        let samePlan = earlier.filter { $0.workout.savedWorkout === saved }
        return samePlan.isEmpty ? earlier : samePlan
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

    /// Fills in last time's numbers, or blanks for an exercise that's never been done.
    /// - Parameter setCount: How many sets to add. Nil means as many as last time.
    private func insertEntryWithPlannedSets(
        for exercise: Exercise, in session: WorkoutSession, order: Int, setCount: Int? = nil
    ) throws {
        let previous = try previousSets(of: exercise, before: session)
            .map { (weightKg: $0.weightKg, reps: $0.reps) }
        Self.insertEntry(for: exercise, in: session, order: order, context: context)
        for index in 0..<(setCount ?? max(1, previous.count)) {
            // Extra sets beyond last time's repeat its final set.
            let set = index < previous.count ? previous[index] : previous.last
            insertPlannedSet(
                weightKg: set?.weightKg ?? 0, reps: set?.reps ?? 0, order: index,
                exercise: exercise, session: session
            )
        }
    }

    @discardableResult
    private func insertPlannedSet(
        weightKg: Double, reps: Int, order: Int, exercise: Exercise?, session: WorkoutSession?
    ) -> ExerciseSet {
        let set = ExerciseSet(weightKg: weightKg, reps: reps, order: order, isCompleted: false)
        context.insert(set)
        set.exercise = exercise
        set.session = session
        return set
    }
}
