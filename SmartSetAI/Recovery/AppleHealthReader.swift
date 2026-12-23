import Foundation
import HealthKit

/// Reads Apple Health, which is also where an Apple Watch's records end up. Never writes to it.
final class AppleHealthReader: HealthReader {
    private let store = HKHealthStore()
    private let sleep = HKCategoryType(.sleepAnalysis)
    private let heartRateVariability = HKQuantityType(.heartRateVariabilitySDNN)
    private let restingHeartRate = HKQuantityType(.restingHeartRate)
    private let workouts = HKObjectType.workoutType()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        try await store.requestAuthorization(
            toShare: [], read: [sleep, heartRateVariability, restingHeartRate, workouts]
        )
    }

    func read(from start: Date, to end: Date) async throws -> HealthData {
        let dates = HKQuery.predicateForSamples(withStart: start, end: end)
        // Leaves out time that was only spent in bed or awake.
        let asleep = NSCompoundPredicate(andPredicateWithSubpredicates: [
            dates,
            HKCategoryValueSleepAnalysis.predicateForSamples(
                equalTo: HKCategoryValueSleepAnalysis.allAsleepValues
            ),
        ])
        let nights = try await HKSampleQueryDescriptor(
            predicates: [.categorySample(type: sleep, predicate: asleep)], sortDescriptors: []
        ).result(for: store)
        let sessions = try await HKSampleQueryDescriptor(
            predicates: [.workout(dates)], sortDescriptors: []
        ).result(for: store)
        return HealthData(
            sleep: nights.map { DateInterval(start: $0.startDate, end: $0.endDate) },
            heartRateVariability: try await samples(
                of: heartRateVariability, in: .secondUnit(with: .milli), matching: dates
            ),
            restingHeartRate: try await samples(
                of: restingHeartRate, in: .count().unitDivided(by: .minute()), matching: dates
            ),
            workouts: sessions.map { DateInterval(start: $0.startDate, end: $0.endDate) }
        )
    }

    private func samples(
        of type: HKQuantityType, in unit: HKUnit, matching predicate: NSPredicate
    ) async throws -> [HealthData.Sample] {
        try await HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: predicate)], sortDescriptors: []
        ).result(for: store).map {
            HealthData.Sample(date: $0.startDate, value: $0.quantity.doubleValue(for: unit))
        }
    }
}
