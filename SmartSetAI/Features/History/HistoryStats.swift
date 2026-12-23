import Foundation

/// How many workouts were finished in one week.
struct WeekStat: Identifiable, Equatable {
    let start: Date
    let count: Int

    var id: Date { start }
}

/// A month's workouts, for one section of the list.
struct WorkoutMonth: Identifiable, Equatable {
    let start: Date
    let workouts: [WorkoutSummary]

    var id: Date { start }
}
