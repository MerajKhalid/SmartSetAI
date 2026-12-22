import Foundation
import Observation

/// The search text and filters for browsing the library.
@Observable
final class LibraryViewModel {
    var searchText = ""
    var muscle: Muscle?
    /// Empty means any equipment.
    var equipment: Set<Equipment> = []
    var onlyAvailable = false

    @ObservationIgnored let library: ExerciseLibrary

    init(library: ExerciseLibrary = .bundled) {
        self.library = library
    }

    /// Clears the text and muscle for finding the next exercise. Keeps the equipment filters,
    /// because what's available doesn't change partway through a workout.
    func startNextSearch() {
        searchText = ""
        muscle = nil
    }

    var isFiltering: Bool { activeFilterCount > 0 }

    var activeFilterCount: Int {
        [muscle != nil, !equipment.isEmpty, onlyAvailable].filter { $0 }.count
    }

    /// For example "Any", "Barbell" or "3 selected".
    var equipmentText: String {
        switch equipment.count {
        case 0: "Any"
        case 1: equipment.first?.displayName ?? ""
        default: "\(equipment.count) selected"
        }
    }

    func results(available: AvailableEquipment) -> [LibraryExercise] {
        library.search(
            searchText, muscle: muscle, equipment: equipment,
            available: onlyAvailable ? available : nil
        )
    }

    /// Exercises that match the search but are left out because of their equipment. Empty until
    /// something is typed, because otherwise it would be most of the library.
    func hiddenResults(available: AvailableEquipment) -> [LibraryExercise] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !equipment.isEmpty || onlyAvailable
        else { return [] }
        let shown = Set(results(available: available).map(\.id))
        return library.search(searchText, muscle: muscle).filter { !shown.contains($0.id) }
    }

    /// What to do instead of a hidden exercise. Also respects the equipment filter.
    func alternatives(
        to exercise: LibraryExercise, available: AvailableEquipment, excluding: [String] = []
    ) -> [LibraryExercise] {
        library.substitutes(
            for: exercise, available: available, equipment: equipment, excluding: excluding
        )
    }
}
