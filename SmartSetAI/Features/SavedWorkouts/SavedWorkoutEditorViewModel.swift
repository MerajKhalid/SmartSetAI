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

    init(repository: any WorkoutRepository, editing workout: SavedWorkoutSummary? = nil) {
        self.repository = repository
        id = workout?.id
        isNew = workout == nil
        name = workout?.name ?? ""
        exercises = workout?.exercises ?? []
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
