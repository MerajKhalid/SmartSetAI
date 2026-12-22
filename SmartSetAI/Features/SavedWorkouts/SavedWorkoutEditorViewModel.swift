import Foundation
import Observation
import SwiftData

/// Creates a new saved workout, or edits an existing one.
@Observable
final class SavedWorkoutEditorViewModel {
    static let defaultSetCount = 3

    var name: String
    var exercises: [PlannedExercise]
    private(set) var exerciseNames: [String] = []
    var errorMessage: String?

    let isNew: Bool
    @ObservationIgnored private let id: PersistentIdentifier?
    @ObservationIgnored private let repository: any WorkoutRepository
    /// Kept here rather than in Add Exercise, so they last from one exercise to the next.
    @ObservationIgnored let exerciseFilters: LibraryViewModel
    @ObservationIgnored private let library: ExerciseLibrary

    init(
        repository: any WorkoutRepository, editing workout: SavedWorkoutSummary? = nil,
        startingWith starter: StarterWorkout? = nil,
        library: ExerciseLibrary = .bundled
    ) {
        self.repository = repository
        self.library = library
        exerciseFilters = LibraryViewModel(library: library)
        id = workout?.id
        isNew = workout == nil
        name = workout?.name ?? starter?.name ?? ""
        exercises = workout?.exercises ?? starter?.exercises ?? []
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !exercises.isEmpty
    }

    func load() {
        do {
            exerciseNames = try repository.exercises().map(\.name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Does nothing if the exercise is already in the list.
    func addExercise(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let isListed = exercises.contains {
            $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame
        }
        guard !trimmed.isEmpty, !isListed else { return }
        exercises.append(PlannedExercise(name: trimmed, setCount: Self.defaultSetCount))
    }

    func missingEquipment(
        for exercise: PlannedExercise, available: AvailableEquipment
    ) -> Equipment? {
        library.missingEquipment(for: exercise.name, available: available)
    }

    /// Keeps the position and number of sets.
    func replaceExercise(named name: String, with newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, name.compare(trimmed, options: .caseInsensitive) != .orderedSame,
              let index = exercises.firstIndex(where: { $0.name == name })
        else { return }
        let isListed = exercises.contains {
            $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame
        }
        if isListed {
            errorMessage = WorkoutRepositoryError.exerciseAlreadyInWorkout.localizedDescription
        } else {
            exercises[index].name = trimmed
        }
    }

    /// Returns true if the workout was saved.
    func save() -> Bool {
        guard canSave else { return false }
        do {
            try repository.saveWorkout(id: id, name: name, exercises: exercises)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
