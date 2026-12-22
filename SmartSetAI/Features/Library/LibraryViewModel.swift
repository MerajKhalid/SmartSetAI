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

    var isFiltering: Bool { muscle != nil || !equipment.isEmpty || onlyAvailable }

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
}
