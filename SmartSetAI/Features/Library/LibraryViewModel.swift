import Foundation
import Observation

/// The search text and filters for browsing the library.
@Observable
final class LibraryViewModel {
    var searchText = ""
    var muscle: Muscle?
    /// Shows only exercises that can be done with My Equipment.
    var onlyAvailable = false

    @ObservationIgnored let library: ExerciseLibrary

    init(library: ExerciseLibrary = .bundled) {
        self.library = library
    }

    /// Clears the text and muscle for finding the next exercise. Keeps the equipment filter,
    /// because what's available doesn't change partway through a workout.
    func startNextSearch() {
        searchText = ""
        muscle = nil
    }

    var isFiltering: Bool { activeFilterCount > 0 }

    var activeFilterCount: Int {
        [muscle != nil, onlyAvailable].filter { $0 }.count
    }

    func results(available: AvailableEquipment) -> [LibraryExercise] {
        library.search(
            searchText, muscle: muscle, available: onlyAvailable ? available : nil
        )
    }

    /// Exercises that match the search but are left out because of their equipment. Empty until
    /// something is typed, because otherwise it would be most of the library.
    func hiddenResults(available: AvailableEquipment) -> [LibraryExercise] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              onlyAvailable
        else { return [] }
        let shown = Set(results(available: available).map(\.id))
        return library.search(searchText, muscle: muscle).filter { !shown.contains($0.id) }
    }

    /// What to do instead of a hidden exercise.
    func alternatives(
        to exercise: LibraryExercise, available: AvailableEquipment, excluding: [String] = []
    ) -> [LibraryExercise] {
        library.substitutes(
            for: exercise, available: available, excluding: excluding
        )
    }
}
