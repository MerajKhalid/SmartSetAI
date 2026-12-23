import Foundation
import Observation
import SwiftData

@Observable
final class TodayViewModel {
    private(set) var active: WorkoutSummary?
    /// The set to do next in the workout in progress. Nil if there isn't one.
    private(set) var nextSet: NextSet?
    /// Goes up each time a set is logged here, so the screen can vibrate.
    private(set) var loggedCount = 0
    /// Workouts the user created to reuse, A to Z.
    private(set) var saved: [SavedWorkoutSummary] = []
    /// Workouts finished today, newest first.
    private(set) var finished: [WorkoutSummary] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var lastLoggedAt: Date?

    init(repository: any WorkoutRepository, now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.now = now
    }

    func load() {
        do {
            let workouts = try repository.workouts()
            let activeWorkout = workouts.first(where: \.isActive)
            active = activeWorkout.map { WorkoutSummary($0) }
            nextSet = try activeWorkout.flatMap {
                try NextSet.find(in: $0, previousSets: repository.previousSets)
            }
            finished = workouts
                .filter { !$0.isActive && Calendar.current.isDate($0.date, inSameDayAs: now()) }
                .map { WorkoutSummary($0) }
            saved = try repository.savedWorkouts().map { SavedWorkoutSummary($0) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Marks the next set done with the numbers shown.
    func logNextSet() {
        guard let set = nextSet, set.canLog else { return }
        // The button stays in place for the set after, so a double tap would log that one too.
        if let lastLoggedAt, now().timeIntervalSince(lastLoggedAt) < 1 { return }
        do {
            try repository.updateSet(
                id: set.id, weightKg: set.weightKg, reps: set.reps, isCompleted: true
            )
            lastLoggedAt = now()
            loggedCount += 1
            load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns the workout to show, or nil to stay on Today. A workout in progress always comes
    /// first, as the widget may not know about it yet.
    func open(_ link: AppLink) -> WorkoutLink? {
        load()
        if link == .choose { return nil }
        if let active { return WorkoutLink(id: active.id) }
        guard case .start(let token) = link else { return nil }
        guard let id = PersistentIdentifier(token: token) else {
            errorMessage = WorkoutRepositoryError.notFound.localizedDescription
            return nil
        }
        return start(savedWorkout: id)
    }

    /// Returns the new workout to open, or nil if it couldn't be started.
    func startQuickWorkout() -> WorkoutLink? { start(savedWorkout: nil) }

    private func start(savedWorkout: PersistentIdentifier?) -> WorkoutLink? {
        do {
            let id = try repository.startWorkout(fromSaved: savedWorkout, at: now())
            load()
            return WorkoutLink(id: id)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
