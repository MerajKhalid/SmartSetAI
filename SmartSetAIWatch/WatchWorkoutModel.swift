import Foundation
import Observation

/// What the watch shows: the iPhone's latest snapshot, plus sets done here that the iPhone
/// hasn't confirmed yet.
@Observable
final class WatchWorkoutModel {
    static let waitingKey = "waitingSets"
    static let recordingKey = "recordingWorkout"

    private(set) var heartRate: Int?
    /// True if the heart rate can't be measured, such as when the user didn't allow it.
    private(set) var recordingFailed = false
    /// Nil when not resting.
    private(set) var rest: ClosedRange<Date>?
    /// Goes up each time a rest runs out, so the watch can tap the wrist.
    private(set) var restsFinished = 0
    private var snapshot: WorkoutSnapshot?
    private var waiting: [SetDone] { didSet { saveWaiting() } }

    @ObservationIgnored private let connection: any PhoneConnection
    @ObservationIgnored private let recorder: any WorkoutRecorder
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var restWait: Task<Void, Never>?
    /// Starting and saving take time, so each waits for the one before.
    @ObservationIgnored private(set) var recording: Task<Void, Never>?
    @ObservationIgnored private var isRecording = false

    init(
        connection: any PhoneConnection, recorder: any WorkoutRecorder,
        defaults: UserDefaults = .standard, now: @escaping () -> Date = { .now }
    ) {
        self.connection = connection
        self.recorder = recorder
        self.defaults = defaults
        self.now = now
        waiting = defaults.data(forKey: Self.waitingKey)
            .flatMap { try? JSONDecoder().decode([SetDone].self, from: $0) } ?? []
        connection.onSnapshot = { [weak self] in self?.receive($0) }
        connection.onReachable = { [weak self] in self?.sendWaiting() }
        recorder.onHeartRate = { [weak self] in self?.heartRate = $0 }
    }

    var unit: WeightUnit { snapshot?.unit ?? .kg }

    /// The workout in progress on the iPhone, if any.
    var workout: WorkoutSnapshot.Workout? {
        guard var workout = snapshot?.workout else { return nil }
        for done in waiting {
            for index in workout.exercises.indices {
                guard let set = workout.exercises[index].sets.firstIndex(where: { $0.id == done.setID })
                else { continue }
                workout.exercises[index].sets[set] = .init(
                    id: done.setID, weightKg: done.weightKg, reps: done.reps, isCompleted: true
                )
            }
        }
        return workout
    }

    var isWaitingForPhone: Bool { !waiting.isEmpty }

    func markDone(set id: String, weightKg: Double, reps: Int) {
        let done = SetDone(id: UUID(), setID: id, weightKg: weightKg, reps: reps, date: now())
        waiting.append(done)
        send(done)
    }

    /// Queued sets can take a while to arrive, so they're sent again directly. The iPhone
    /// ignores any that it already has.
    private func sendWaiting() {
        waiting.forEach(send)
    }

    private func send(_ done: SetDone) {
        guard let data = try? JSONEncoder().encode(done) else { return }
        connection.send(setDone: data)
    }

    private func receive(_ data: Data) {
        guard let new = try? JSONDecoder().decode(WorkoutSnapshot.self, from: data),
              new.sentAt >= snapshot?.sentAt ?? .distantPast else { return }
        snapshot = new
        let sets = Set(new.workout?.exercises.flatMap(\.sets).map(\.id) ?? [])
        let remaining = waiting.filter { !new.handled.contains($0.id) && sets.contains($0.setID) }
        if remaining != waiting { waiting = remaining }
        updateRest(new.rest)
        record(new)
    }

    private func saveWaiting() {
        defaults.set(try? JSONEncoder().encode(waiting), forKey: Self.waitingKey)
    }

    // MARK: - Rest

    private func updateRest(_ new: ClosedRange<Date>?) {
        restWait?.cancel()
        rest = new.flatMap { $0.upperBound > now() ? $0 : nil }
        guard let end = rest?.upperBound else { return }
        let seconds = end.timeIntervalSince(now())
        restWait = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            rest = nil
            restsFinished += 1
        }
    }

    // MARK: - Heart rate

    /// Starts, saves or throws away the recording to match the workout on the iPhone.
    private func record(_ snapshot: WorkoutSnapshot) {
        let previous = recording
        recording = Task {
            await previous?.value
            await matchRecording(to: snapshot)
        }
    }

    private func matchRecording(to snapshot: WorkoutSnapshot) async {
        let current = defaults.string(forKey: Self.recordingKey)
        let wanted = snapshot.workout?.id
        if current != nil, !isRecording, !recordingFailed {
            // The watch app was closed in the middle of it.
            isRecording = await recorder.resume()
        }
        if current == wanted, isRecording || recordingFailed || wanted == nil { return }

        if isRecording {
            if let finished = snapshot.recentlyFinished.first(where: { $0.id == current }) {
                await recorder.finish(at: finished.endedAt)
            } else if current != wanted {
                await recorder.discard()
            }
            isRecording = false
        }
        heartRate = nil
        recordingFailed = false
        defaults.set(wanted, forKey: Self.recordingKey)
        guard wanted != nil else { return }
        do {
            try await recorder.start()
            isRecording = true
        } catch {
            // Sets can still be logged.
            recordingFailed = true
        }
    }
}
