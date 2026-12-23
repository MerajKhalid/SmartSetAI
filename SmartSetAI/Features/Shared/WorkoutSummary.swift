import Foundation
import SwiftData
import SwiftUI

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

    /// For example "1 hr, 5 min".
    static func format(duration: TimeInterval) -> String {
        guard duration >= 60 else { return "Under 1 min" }
        // Whole minutes, rounded down, to match what the timer showed.
        let minutes = Int(duration / 60)
        return Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

struct WorkoutSummaryRow: View {
    let summary: WorkoutSummary
    let showsDate: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(summary.name).font(.headline)
            if showsDate {
                Text(summary.startedAt, format: .dateTime.weekday(.wide).month().day().year())
            }
            if !summary.exerciseNames.isEmpty {
                Text(summary.exerciseNames.formatted(.list(type: .and)))
            }
            HStack(spacing: 12) {
                Text("^[\(summary.setCount) set](inflect: true)")
                if let duration = summary.durationText {
                    Label(duration, systemImage: "clock")
                }
            }
            .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }
}
