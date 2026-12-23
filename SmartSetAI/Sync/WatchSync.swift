import Foundation
import Observation
import SwiftData

/// Keeps the watch up to date, and saves the sets done on it.
@Observable
final class WatchSync {
    static let handledKey = "handledWatchSets"
    private static let maxHandled = 50

    /// Goes up when the watch changed the workout, so that open screens can reload.
    private(set) var changeCount = 0
    /// While saving a set from the watch, when it was done. That can be a while ago if the watch
    /// was out of range.
    @ObservationIgnored private(set) var doneAt: Date?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let rest: RestTimer
    @ObservationIgnored private let connection: any WatchConnection
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var lastSent: WorkoutSnapshot?

    init(
        repository: any WorkoutRepository, rest: RestTimer, connection: any WatchConnection,
        defaults: UserDefaults = .standard, now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.rest = rest
        self.connection = connection
        self.defaults = defaults
        self.now = now
        connection.onReceive = { [weak self] in self?.receive($0) }
        connection.onReady = { [weak self] in
            self?.lastSent = nil
            self?.send()
        }
    }

    /// Does nothing if the watch was already sent the same.
    func send() {
        guard var snapshot = try? snapshot() else { return }
        if let lastSent {
            snapshot.sentAt = lastSent.sentAt
            guard snapshot != lastSent else { return }
            snapshot.sentAt = now()
        }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        lastSent = snapshot
        connection.send(snapshot: data)
    }

    // MARK: - Sets from the watch

    private func receive(_ data: Data) -> Data? {
        if let done = try? JSONDecoder().decode(SetDone.self, from: data) { save(done) }
        return try? JSONEncoder().encode(snapshot())
    }

    private func save(_ done: SetDone) {
        // The watch sends a set again if it isn't sure that it arrived. By then, the user may
        // have corrected it here.
        guard !handled.contains(done.id) else { return }
        do {
            let sets = try repository.activeWorkout()?.sets ?? []
            // It may have been deleted here, or the workout may be over.
            if let set = sets.first(where: { $0.persistentModelID.token == done.setID }) {
                // Before saving, because saving sends the watch a snapshot that includes this.
                markHandled(done)
                doneAt = done.date
                defer { doneAt = nil }
                try repository.updateSet(
                    id: set.persistentModelID, weightKg: done.weightKg, reps: done.reps,
                    isCompleted: true
                )
                changeCount += 1
            } else {
                markHandled(done)
                send()
            }
        } catch {
            // Not saved, so the watch must not think it was.
            handled.removeAll { $0 == done.id }
        }
    }

    private var handled: [UUID] {
        get { (defaults.stringArray(forKey: Self.handledKey) ?? []).compactMap(UUID.init) }
        set { defaults.set(newValue.map(\.uuidString), forKey: Self.handledKey) }
    }

    private func markHandled(_ done: SetDone) {
        handled = (handled + [done.id]).suffix(Self.maxHandled)
    }

    // MARK: - Snapshot

    private func snapshot() throws -> WorkoutSnapshot {
        let workouts = try repository.workouts()
        return WorkoutSnapshot(
            workout: workouts.first(where: \.isActive).flatMap { Self.item($0) },
            recentlyFinished: workouts.filter { !$0.isActive }.prefix(5).compactMap { workout in
                guard let id = workout.persistentModelID.token, let end = workout.endedAt
                else { return nil }
                return .init(id: id, endedAt: end)
            },
            unit: defaults.string(forKey: WeightUnit.storageKey)
                .flatMap(WeightUnit.init) ?? .regionDefault(),
            rest: rest.rest, handled: handled, sentAt: now()
        )
    }

    private static func item(_ workout: WorkoutSession) -> WorkoutSnapshot.Workout? {
        guard let id = workout.persistentModelID.token else { return nil }
        return .init(
            id: id, name: workout.name, startedAt: workout.date,
            exercises: workout.sortedEntries.compactMap { entry in
                guard let id = entry.persistentModelID.token, let exercise = entry.exercise
                else { return nil }
                return .init(id: id, name: exercise.name, sets: entry.sortedSets.compactMap { set in
                    set.persistentModelID.token.map {
                        .init(
                            id: $0, weightKg: set.weightKg, reps: set.reps,
                            isCompleted: set.isCompleted
                        )
                    }
                })
            }
        )
    }
}
