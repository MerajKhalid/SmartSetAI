import Foundation

struct CalendarDay: Identifiable, Equatable {
    let date: Date
    let number: Int
    let isToday: Bool
    /// The workouts started that day, earliest first.
    let workouts: [WorkoutSummary]

    var id: Date { date }
}
