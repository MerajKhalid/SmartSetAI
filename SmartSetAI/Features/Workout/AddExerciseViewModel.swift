import Foundation
import Observation

/// Searches the user's own exercises and the library together.
@Observable
final class AddExerciseViewModel {
    let filters: LibraryViewModel
    /// A picked exercise that needs equipment the user doesn't have, waiting for a decision.
    var unavailablePick: LibraryExercise?

    @ObservationIgnored private let savedNames: [String]
    @ObservationIgnored private let alreadyAdded: [String]

    init(
        savedNames: [String], alreadyAdded: [String], filters: LibraryViewModel = LibraryViewModel()
    ) {
        self.savedNames = savedNames
        self.alreadyAdded = alreadyAdded
        self.filters = filters
    }

    var typedName: String {
        filters.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The user's exercises. Ones they made up have no known muscle or equipment, so they're
    /// hidden while a filter is on.
    func savedResults(available: AvailableEquipment) -> [String] {
        let matching = Set(filters.results(available: available).map { $0.name.lowercased() })
        return savedNames.filter { name in
            if matching.contains(name.lowercased()) { return true }
            return !filters.isFiltering
                && (typedName.isEmpty || name.localizedCaseInsensitiveContains(typedName))
        }
    }

    /// Library exercises the user hasn't used yet.
    func libraryResults(available: AvailableEquipment) -> [LibraryExercise] {
        let saved = Set(savedNames.map { $0.lowercased() })
        return filters.results(available: available)
            .filter { !saved.contains($0.name.lowercased()) }
    }

    /// The typed text, if it can be added as the user's own exercise. Nil when it's blank or
    /// the same exercise is already in the results.
    func customName(available: AvailableEquipment) -> String? {
        let results = savedResults(available: available)
            + libraryResults(available: available).map(\.name)
            + filters.hiddenResults(available: available).map(\.name)
        let isListed = results.contains {
            $0.compare(typedName, options: .caseInsensitive) == .orderedSame
        }
        return typedName.isEmpty || isListed ? nil : typedName
    }

    /// Returns true if the exercise can be added right away. Otherwise sets `unavailablePick`.
    func pick(_ name: String, available: AvailableEquipment) -> Bool {
        guard let exercise = filters.library.exercise(named: name),
              !available[exercise.equipment]
        else { return true }
        unavailablePick = exercise
        return false
    }

    /// What to do instead of an exercise hidden by the filters.
    func alternatives(
        to exercise: LibraryExercise, available: AvailableEquipment
    ) -> [LibraryExercise] {
        filters.alternatives(to: exercise, available: available, excluding: alreadyAdded)
    }

    func substitutes(
        for exercise: LibraryExercise, available: AvailableEquipment
    ) -> [LibraryExercise] {
        filters.library.substitutes(for: exercise, available: available, excluding: alreadyAdded)
    }
}
