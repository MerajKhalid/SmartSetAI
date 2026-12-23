import Foundation
import SwiftData

struct WorkoutSummary: Identifiable, Equatable {
    let id: PersistentIdentifier
    let name: String
    let startedAt: Date
    /// Nil while in progress, and for workouts saved before the timer existed.
    let duration: TimeInterval?
    let setCount: Int
    let exerciseNames: [String]

    init(_ workout: WorkoutSession) {
        id = workout.persistentModelID
        name = workout.name
        startedAt = workout.date
        duration = workout.endedAt?.timeIntervalSince(workout.date)
        setCount = workout.sets.count(where: \.isCompleted)
        exerciseNames = workout.sortedEntries.compactMap { $0.exercise?.name }
    }

    var durationText: String? {
        duration.map { Self.format(duration: $0) }
    }

    /// Whole minutes, rounded down. "<1" for a very short workout.
    var minutesText: String? {
        duration.map { $0 < 60 ? "<1" : Int($0 / 60).formatted() }
    }

    /// For example "1 hr, 5 min".
    static func format(duration: TimeInterval) -> String {
        guard duration >= 60 else { return "Under 1 min" }
        // Whole minutes, rounded down, to match what the timer showed.
        let minutes = Int(duration / 60)
        return Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}
