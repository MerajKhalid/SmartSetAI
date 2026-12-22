import Foundation
import Observation

@Observable
final class HistoryViewModel {
    /// Finished workouts, newest first.
    private(set) var workouts: [WorkoutSummary] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
    }

    func load() {
        do {
            workouts = try repository.workouts().filter { !$0.isActive }.map { WorkoutSummary($0) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
