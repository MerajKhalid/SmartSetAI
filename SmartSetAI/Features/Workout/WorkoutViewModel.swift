import Foundation
import Observation
import SwiftData

/// One editable row. Text is kept separately from the numbers so half-typed input isn't lost.
struct SetDraft: Identifiable, Equatable {
    let id: PersistentIdentifier
    var weightText: String
    var repsText: String
    /// Nil when the text isn't a valid weight. Only re-read when the text is edited, because
    /// converting rounded on-screen text back to kilograms would slowly change the weight.
    var weightKg: Double?
    var reps: Int?
    var isCompleted: Bool

    var isValid: Bool { weightKg != nil && reps != nil }
}

struct WorkoutEntry: Identifiable {
    let id: PersistentIdentifier
    let exercise: ExerciseLink
    /// What was lifted the last time this exercise was done.
    let lastTime: [SetRow]
    /// What earlier workouts suggest. Nil when suggestions are off or the workout is over.
    let startingRecommendation: Recommendation?
    /// Nil when suggestions are off or the workout is over.
    let engine: ProgressionEngine?
    var sets: [SetDraft]

    /// The weight to use next. Worked out from the sets each time, so marking one done or not
    /// done updates it. Nil once there are no sets left to use it for.
    var recommendation: Recommendation? {
        guard let engine, !sets.allSatisfy(\.isCompleted) else { return nil }
        let done = sets.filter(\.isCompleted).compactMap { set -> PastSet? in
            guard let weightKg = set.weightKg, let reps = set.reps else { return nil }
            return PastSet(weightKg: weightKg, reps: reps)
        }
        return engine.recommend(after: done, startingWith: startingRecommendation)
    }
}

@Observable
final class WorkoutViewModel {
    private(set) var summary: WorkoutSummary?
    private(set) var isActive = false
    private(set) var entries: [WorkoutEntry] = []
    private(set) var exerciseNames: [String] = []
    /// True once the workout no longer exists, so its screen should close.
    private(set) var isGone = false
    private(set) var unit = WeightUnit.kg
    /// Nil when suggestions are turned off.
    @ObservationIgnored private var repRange: RepRange?
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    /// Kept here rather than in Add Exercise, so they last from one exercise to the next.
    @ObservationIgnored let exerciseFilters: LibraryViewModel
    @ObservationIgnored private let library: ExerciseLibrary
    @ObservationIgnored private let workoutID: PersistentIdentifier
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let locale: Locale
    @ObservationIgnored private let numberFormatter: NumberFormatter

    init(
        repository: any WorkoutRepository, workout: WorkoutLink,
        library: ExerciseLibrary = .bundled, locale: Locale = .current, now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.library = library
        exerciseFilters = LibraryViewModel(library: library)
        workoutID = workout.id
        self.now = now
        self.locale = locale
        // Uses the locale because many regions type "62,5" rather than "62.5".
        numberFormatter = NumberFormatter()
        numberFormatter.numberStyle = .decimal
        numberFormatter.locale = locale
    }

    var unfinishedSetCount: Int {
        entries.flatMap(\.sets).filter { !$0.isCompleted }.count
    }

    /// - Parameter repRange: The reps to aim for, or nil to show no suggestions.
    func load(unit: WeightUnit, repRange: RepRange? = nil) {
        self.unit = unit
        self.repRange = repRange
        reload()
    }

    // MARK: - Workout

    /// Returns true if the workout was finished.
    func finish() -> Bool {
        attempt { try repository.finishWorkout(id: workoutID, at: now()) }
    }

    func deleteWorkout() {
        attempt { try repository.deleteWorkout(id: workoutID) }
    }

    // MARK: - Exercises

    func addExercise(named name: String) {
        attempt { try repository.addExercise(named: name, toWorkout: workoutID) }
    }

    /// The equipment an exercise still to be done needs that the user doesn't have.
    func missingEquipment(for entry: WorkoutEntry, available: AvailableEquipment) -> Equipment? {
        guard isActive, !isStarted(entry) else { return nil }
        return library.missingEquipment(for: entry.exercise.name, available: available)
    }

    /// A started exercise can't be swapped, because its finished sets would be lost.
    func isStarted(_ entry: WorkoutEntry) -> Bool {
        entry.sets.contains(where: \.isCompleted)
    }

    func swapExercise(named name: String, with newName: String) {
        guard name.compare(newName, options: .caseInsensitive) != .orderedSame,
              let entry = entries.first(where: { $0.exercise.name == name })
        else { return }
        attempt { try repository.swapExercise(inEntry: entry.id, with: newName) }
    }

    func removeEntry(id: PersistentIdentifier) {
        attempt { try repository.removeEntry(id: id) }
    }

    // MARK: - Sets

    func addSet(toEntry id: PersistentIdentifier) {
        attempt { try repository.addSet(toEntry: id) }
    }

    func deleteSet(id: PersistentIdentifier) {
        attempt { try repository.deleteSet(id: id) }
    }

    func setWeight(_ text: String, forSet id: PersistentIdentifier) {
        edit(id) { set in
            // Text fields can report unchanged text, for example when they gain focus.
            guard set.weightText != text else { return }
            set.weightText = text
            set.weightKg = number(from: text).flatMap { $0 >= 0 ? unit.toKg($0) : nil }
        }
    }

    func setReps(_ text: String, forSet id: PersistentIdentifier) {
        edit(id) { set in
            set.repsText = text
            set.reps = number(from: text).flatMap { Int(exactly: $0) }.flatMap { $0 >= 1 ? $0 : nil }
        }
    }

    func toggleCompleted(set id: PersistentIdentifier) {
        edit(id) { set in
            if set.isCompleted {
                set.isCompleted = false
            } else if set.isValid {
                set.isCompleted = true
            }
        }
    }

    // MARK: - Suggestions

    /// False once every set the suggestion applies to already has its weight.
    func canUseRecommendation(for entry: WorkoutEntry) -> Bool {
        !setsToFill(in: entry).isEmpty
    }

    /// Fills in the weight only. The reps are up to the user.
    func useRecommendation(forEntry id: PersistentIdentifier) {
        guard let entry = entries.first(where: { $0.id == id }),
              let weightKg = entry.recommendation?.weightKg
        else { return }
        for set in setsToFill(in: entry) {
            edit(set.id) {
                $0.weightKg = weightKg
                $0.weightText = unit.editableText(kg: weightKg, locale: locale)
            }
        }
    }

    /// Leaves out finished sets, and sets lighter than last time's heaviest, which are warm-ups.
    private func setsToFill(in entry: WorkoutEntry) -> [SetDraft] {
        guard let recommendation = entry.recommendation, let weightKg = recommendation.weightKg
        else { return [] }
        // Allows for tiny differences from converting between pounds and kilograms.
        let tolerance = 0.01
        return entry.sets.filter { set in
            guard !set.isCompleted else { return false }
            // Body weight sets start at 0 rather than empty, so no reps also means blank.
            guard let current = set.weightKg, current > 0 || set.reps != nil else { return true }
            let isWarmUp = current < recommendation.warmUpBelowKg - tolerance
            let isFilled = abs(current - weightKg) < tolerance
            return !isWarmUp && !isFilled
        }
    }

    // MARK: - Helpers

    /// Changes a row and saves it. A completed set with invalid text (such as while retyping
    /// a number) isn't saved, so its last good values are kept.
    private func edit(_ id: PersistentIdentifier, _ change: (inout SetDraft) -> Void) {
        for entryIndex in entries.indices {
            guard let setIndex = entries[entryIndex].sets.firstIndex(where: { $0.id == id })
            else { continue }
            let before = entries[entryIndex].sets[setIndex]
            var set = before
            change(&set)
            guard set != before else { return }
            entries[entryIndex].sets[setIndex] = set
            guard set.isValid || !set.isCompleted else { return }
            do {
                try repository.updateSet(
                    id: id, weightKg: set.weightKg ?? 0, reps: set.reps ?? 0,
                    isCompleted: set.isCompleted
                )
            } catch {
                entries[entryIndex].sets[setIndex] = before
                errorMessage = error.localizedDescription
            }
            return
        }
    }

    @discardableResult
    private func attempt(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            reload()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func reload() {
        do {
            guard let workout = try repository.workout(id: workoutID) else {
                isGone = true
                return
            }
            entries = try workout.sortedEntries.compactMap { entry in
                guard let exercise = entry.exercise else { return nil }
                let equipment = library.exercise(named: exercise.name)?.equipment
                let usesBodyWeight = equipment == .bodyOnly
                let engine = workout.isActive ? repRange.map {
                    ProgressionEngine(
                        range: $0, unit: unit,
                        roundsToStep: roundsToStep(exercise.name, equipment: equipment)
                    )
                } : nil
                return WorkoutEntry(
                    id: entry.persistentModelID,
                    exercise: ExerciseLink(id: exercise.persistentModelID, name: exercise.name),
                    lastTime: try repository.previousSets(for: entry).map { SetRow($0) },
                    startingRecommendation: try engine.flatMap {
                        let history = try repository.history(for: entry)
                        // "Pick a weight" makes no sense for push-ups.
                        if usesBodyWeight && history.workouts.isEmpty { return nil }
                        return $0.recommend(from: history, on: workout.date)
                    },
                    engine: engine,
                    sets: entry.sortedSets.map { draft($0, usesBodyWeight: usesBodyWeight) }
                )
            }
            summary = WorkoutSummary(workout)
            isActive = workout.isActive
            exerciseNames = try repository.exercises().map(\.name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// True for dumbbells. An exercise the user made up, such as "Shoulder Press", might use
    /// them, so it counts too unless its name says otherwise.
    private func roundsToStep(_ name: String, equipment: Equipment?) -> Bool {
        if let equipment { return equipment == .dumbbell }
        if name.localizedCaseInsensitiveContains("dumbbell") { return true }
        return !["squat", "machine", "barbell", "cable"].contains {
            name.localizedCaseInsensitiveContains($0)
        }
    }

    private func draft(_ set: ExerciseSet, usesBodyWeight: Bool) -> SetDraft {
        // A new set is stored as 0 × 0 but its weight should look empty, except for body weight
        // exercises, where 0 is right and only the reps need typing.
        let isBlank = !set.isCompleted && set.weightKg == 0 && set.reps == 0 && !usesBodyWeight
        return SetDraft(
            id: set.persistentModelID,
            weightText: isBlank ? "" : unit.editableText(kg: set.weightKg, locale: locale),
            repsText: set.reps == 0 ? "" : set.reps.formatted(.number.grouping(.never).locale(locale)),
            weightKg: isBlank ? nil : set.weightKg,
            reps: set.reps == 0 ? nil : set.reps,
            isCompleted: set.isCompleted
        )
    }

    private func number(from text: String) -> Double? {
        let value = numberFormatter.number(from: text.trimmingCharacters(in: .whitespaces))
        return value.map(\.doubleValue).flatMap { $0.isFinite ? $0 : nil }
    }
}
