import Foundation
import Observation

@Observable
final class TodayViewModel {
    private(set) var active: WorkoutSummary?
    /// Workouts the user created to reuse, A to Z.
    private(set) var saved: [SavedWorkoutSummary] = []
    /// Workouts finished today, newest first.
    private(set) var finished: [WorkoutSummary] = []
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
            saved = try repository.savedWorkouts().map { SavedWorkoutSummary($0) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns the new workout to open, or nil if it couldn't be started.
    func startQuickWorkout() -> WorkoutLink? {
        do {
            let id = try repository.startWorkout(fromSaved: nil, at: now())
            load()
            return WorkoutLink(id: id)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
