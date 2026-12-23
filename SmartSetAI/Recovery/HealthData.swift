import Foundation

/// Recent records from Apple Health, before any math is done on them.
struct HealthData: Equatable {
    struct Sample: Equatable {
        let date: Date
        let value: Double
    }

    /// Time asleep only, not time in bed.
    var sleep: [DateInterval] = []
    /// Milliseconds.
    var heartRateVariability: [Sample] = []
    /// Beats per minute.
    var restingHeartRate: [Sample] = []
    var workouts: [DateInterval] = []
}
