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
    /// How the form check went. Nil if there wasn't one.
    var formText: String?

    var isValid: Bool { weightKg != nil && reps != nil }
    /// What still needs typing before the set can be marked done.
    var missingField: SetField? {
        if weightKg == nil { return .weight(id) }
        return reps == nil ? .reps(id) : nil
    }
}

/// A text field in the workout, so the keyboard can be sent to it.
enum SetField: Hashable {
    case weight(PersistentIdentifier)
    case reps(PersistentIdentifier)
}

struct WorkoutEntry: Identifiable {
    let id: PersistentIdentifier
    let exercise: ExerciseLink
    /// Any weight is then extra, such as a belt.
    let usesBodyWeight: Bool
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
    /// Goes up when a set is marked done with more weight than ever before.
    private(set) var recordCount = 0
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

    var setCount: Int { entries.reduce(0) { $0 + $1.sets.count } }

    var completedSetCount: Int { setCount - unfinishedSetCount }

    var unfinishedSetCount: Int {
        entries.flatMap(\.sets).count { !$0.isCompleted }
    }

    /// The first set still to do, so its row can stand out.
    var nextSetID: PersistentIdentifier? {
        isActive ? entries.flatMap(\.sets).first { !$0.isCompleted }?.id : nil
    }

    /// - Parameter repRange: The reps to aim for, or nil to show no suggestions.
    func load(unit: WeightUnit, repRange: RepRange? = nil) {
        self.unit = unit
        self.repRange = repRange
        reload()
    }

    /// For a change made on the watch. The user may be halfway through typing a number here.
    func reloadKeepingEdits() {
        let before = entries.flatMap(\.sets)
        reload()
        for entry in entries.indices {
            for index in entries[entry].sets.indices {
                let new = entries[entry].sets[index]
                guard let old = before.first(where: { $0.id == new.id }),
                      old.isCompleted == new.isCompleted,
                      // Otherwise the saved numbers are the newest.
                      !old.isValid || (old.weightKg == new.weightKg && old.reps == new.reps)
                else { continue }
                entries[entry].sets[index] = old
            }
        }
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

    /// Returns the field to fill in first, if the set can't be marked done yet.
    @discardableResult
    func toggleCompleted(set id: PersistentIdentifier) -> SetField? {
        var missing: SetField?
        edit(id) { set in
            if set.isCompleted {
                set.isCompleted = false
            } else if set.isValid {
                set.isCompleted = true
            } else {
                missing = set.missingField
            }
        }
        if isRecord(id) { recordCount += 1 }
        return missing
    }

    /// Only decides whether to vibrate, so if history can't be read it's simply not a record.
    private func isRecord(_ id: PersistentIdentifier) -> Bool {
        guard let entry = entries.first(where: { $0.sets.contains { $0.id == id } }),
              let set = entry.sets.first(where: { $0.id == id }), set.isCompleted,
              let weightKg = set.weightKg,
              let sets = try? repository.completedSets(forExercise: entry.exercise.id)
        else { return false }
        let others = sets.filter { $0.persistentModelID != id }.map(\.weightKg)
        return PersonalRecord.isRecord(
            weightKg: weightKg, exerciseName: entry.exercise.name, otherWeightsKg: others
        )
    }

    // MARK: - Form check

    /// Nil when the exercise can't be checked or has no sets left to do.
    func formCheck(for entry: WorkoutEntry) -> FormCheckRequest? {
        guard isActive, let guide = FormGuide.guide(forExerciseNamed: entry.exercise.name),
              let index = entry.sets.firstIndex(where: { !$0.isCompleted })
        else { return nil }
        return FormCheckRequest(
            id: entry.sets[index].id, exerciseName: entry.exercise.name, setNumber: index + 1,
            guide: guide
        )
    }

    /// Fills in the reps. Marking the set done is left to the user, in case of a miscount.
    func useFormResult(_ result: FormResult, forSet id: PersistentIdentifier) {
        guard result.reps > 0 else { return }
        attempt { try repository.saveFormResult(result, forSet: id) }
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

    /// Every unfinished set that doesn't have the suggested weight yet.
    private func setsToFill(in entry: WorkoutEntry) -> [SetDraft] {
        guard let weightKg = entry.recommendation?.weightKg else { return [] }
        return entry.sets.filter { set in
            guard !set.isCompleted else { return false }
            guard let current = set.weightKg else { return true }
            // Allows for tiny differences from converting between pounds and kilograms.
            return abs(current - weightKg) >= 0.01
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
            let advisor = workout.isActive ? repRange.map {
                ExerciseAdvisor(range: $0, unit: unit, library: library)
            } : nil
            entries = try workout.sortedEntries.compactMap { entry in
                guard let exercise = entry.exercise else { return nil }
                let usesBodyWeight = library.exercise(named: exercise.name)?.equipment == .bodyOnly
                return WorkoutEntry(
                    id: entry.persistentModelID,
                    exercise: ExerciseLink(id: exercise.persistentModelID, name: exercise.name),
                    usesBodyWeight: usesBodyWeight,
                    lastTime: try repository.previousSets(for: entry).map { SetRow($0) },
                    startingRecommendation: try advisor?.startingRecommendation(
                        for: exercise.name, from: repository.history(for: entry), on: workout.date
                    ),
                    engine: advisor?.engine(for: exercise.name),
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

    private func draft(_ set: ExerciseSet, usesBodyWeight: Bool) -> SetDraft {
        // A new set is stored as 0 × 0 but its weight should look empty, except for body weight
        // exercises, where 0 is right and only the reps need typing.
        // A form check fills in the reps of a set whose weight may still need typing.
        let hasNoTypedReps = set.reps == 0 || set.formScore != nil
        let isBlank = !set.isCompleted && set.weightKg == 0 && hasNoTypedReps && !usesBodyWeight
        return SetDraft(
            id: set.persistentModelID,
            weightText: isBlank ? "" : unit.editableText(kg: set.weightKg, locale: locale),
            repsText: set.reps == 0 ? "" : set.reps.formatted(.number.grouping(.never).locale(locale)),
            weightKg: isBlank ? nil : set.weightKg,
            reps: set.reps == 0 ? nil : set.reps,
            isCompleted: set.isCompleted,
            formText: set.formText
        )
    }

    private func number(from text: String) -> Double? {
        let value = numberFormatter.number(from: text.trimmingCharacters(in: .whitespaces))
        return value.map(\.doubleValue).flatMap { $0.isFinite ? $0 : nil }
    }
}
