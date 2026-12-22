import Foundation
import Observation
import SwiftData

@Observable
final class TodayViewModel {
    private(set) var groups: [ExerciseGroup] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let now: () -> Date

    init(repository: any WorkoutRepository, now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.now = now
    }

    func load() {
        do {
            groups = ExerciseGroup.make(from: try repository.session(on: now())?.sets ?? [])
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSet(id: PersistentIdentifier) {
        do {
            try repository.deleteSet(id: id)
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
