import Foundation
import Observation

@Observable
final class SavedWorkoutViewModel {
    private(set) var workout: SavedWorkoutSummary?
    /// False while another workout is in progress.
    private(set) var canStart = false
    /// True once the saved workout no longer exists, so its screen should close.
    private(set) var isGone = false
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let link: SavedWorkoutLink
    @ObservationIgnored private let now: () -> Date

    init(
        repository: any WorkoutRepository, link: SavedWorkoutLink,
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.link = link
        self.now = now
    }

    func load() {
        do {
            workout = try repository.savedWorkout(id: link.id).map { SavedWorkoutSummary($0) }
            isGone = workout == nil
            canStart = try repository.activeWorkout() == nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns the new workout to open, or nil if it couldn't be started.
    func start() -> WorkoutLink? {
        do {
            return WorkoutLink(id: try repository.startWorkout(fromSaved: link.id, at: now()))
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func delete() {
        do {
            try repository.deleteSavedWorkout(id: link.id)
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
