import Foundation
import HealthKit

/// Measures the heart rate during a workout, and saves the workout to Apple Health at the end.
/// A protocol for tests, which have no heart rate.
protocol WorkoutRecorder: AnyObject {
    var onHeartRate: ((Int) -> Void)? { get set }
    /// Asks the user for permission the first time only.
    func start() async throws
    /// Carries on after the watch app was closed unexpectedly. Returns false if it can't.
    func resume() async -> Bool
    func finish(at date: Date) async
    /// Ends without saving anything.
    func discard() async
}

final class HealthWorkoutRecorder: NSObject, WorkoutRecorder {
    var onHeartRate: ((Int) -> Void)?

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    func start() async throws {
        // Active energy is what counts toward the Move ring.
        try await store.requestAuthorization(
            toShare: [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned)],
            read: [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)]
        )
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        connect(session)
        builder?.dataSource = HKLiveWorkoutDataSource(
            healthStore: store, workoutConfiguration: configuration
        )
        let start = Date.now
        session.startActivity(with: start)
        do {
            try await builder?.beginCollection(at: start)
        } catch {
            await discard()
            throw error
        }
    }

    func resume() async -> Bool {
        guard let session = try? await store.recoverActiveWorkoutSession() else { return false }
        connect(session)
        builder?.dataSource = HKLiveWorkoutDataSource(
            healthStore: store, workoutConfiguration: session.workoutConfiguration
        )
        return true
    }

    func finish(at date: Date) async {
        guard let session, let builder else { return }
        // The news can arrive late, and a workout can't end before it started.
        let end = max(date, builder.startDate ?? date)
        session.end()
        // On an error there's nothing the user can do. Their sets are safe on the iPhone.
        try? await builder.endCollection(at: end)
        _ = try? await builder.finishWorkout()
        clear()
    }

    func discard() async {
        session?.end()
        builder?.discardWorkout()
        clear()
    }

    private func connect(_ session: HKWorkoutSession) {
        self.session = session
        builder = session.associatedWorkoutBuilder()
        builder?.delegate = self
    }

    private func clear() {
        session = nil
        builder = nil
    }
}

extension HealthWorkoutRecorder: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        let type = HKQuantityType(.heartRate)
        guard collectedTypes.contains(type),
              let latest = workoutBuilder.statistics(for: type)?.mostRecentQuantity()
        else { return }
        let rate = latest.doubleValue(for: .count().unitDivided(by: .minute()))
        Task { @MainActor in onHeartRate?(Int(rate.rounded())) }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
