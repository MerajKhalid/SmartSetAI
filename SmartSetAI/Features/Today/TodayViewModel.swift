import Foundation
import Observation
import SwiftData

@Observable
final class TodayViewModel {
    private(set) var active: WorkoutSummary?
    /// Workouts finished today, newest first.
    private(set) var finished: [WorkoutSummary] = []
    /// Names of past workouts, most recent first, for starting one again.
    private(set) var savedNames: [String] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let now: () -> Date

    init(repository: any WorkoutRepository, now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.now = now
    }

    func load() {
        do {
            let workouts = try repository.workouts()
            active = workouts.first(where: \.isActive).map { WorkoutSummary($0) }
            finished = workouts
                .filter { !$0.isActive && Calendar.current.isDate($0.date, inSameDayAs: now()) }
                .map { WorkoutSummary($0) }
            var seen = Set<String>()
            savedNames = workouts.map(\.name).filter { seen.insert($0.lowercased()).inserted }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns the new workout to open, or nil if it couldn't be started.
    func startWorkout(named name: String) -> WorkoutLink? {
        do {
            let id = try repository.startWorkout(named: name, at: now())
            load()
            return WorkoutLink(id: id)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
