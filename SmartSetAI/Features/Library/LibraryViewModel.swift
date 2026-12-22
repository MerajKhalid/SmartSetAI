import Foundation
import Observation

/// The search text and filters for browsing the library.
@Observable
final class LibraryViewModel {
    var searchText = ""
    var muscle: Muscle?
    var equipment: Equipment?
    var onlyAvailable = false

    @ObservationIgnored let library: ExerciseLibrary

    init(library: ExerciseLibrary = .bundled) {
        self.library = library
    }

    var isFiltering: Bool { muscle != nil || equipment != nil || onlyAvailable }

    func results(available: AvailableEquipment) -> [LibraryExercise] {
        library.search(
            searchText, muscle: muscle, equipment: equipment,
            available: onlyAvailable ? available : nil
        )
    }
}
