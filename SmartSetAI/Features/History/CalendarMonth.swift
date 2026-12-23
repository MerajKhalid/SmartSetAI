import Foundation

/// One month of the calendar.
struct CalendarMonth: Identifiable, Equatable {
    let start: Date
    /// Empty places before the 1st, so each day is below its weekday.
    let leadingBlanks: Int
    let days: [CalendarDay]

    var id: Date { start }
    var workoutCount: Int { days.reduce(0) { $0 + $1.workouts.count } }

    /// The days split into rows of seven. Only the first row can have empty places in front.
    var weeks: [CalendarWeek] {
        var weeks: [CalendarWeek] = []
        var rest = days[...]
        while !rest.isEmpty {
            let blanks = weeks.isEmpty ? leadingBlanks : 0
            weeks.append(CalendarWeek(leadingBlanks: blanks, days: Array(rest.prefix(7 - blanks))))
            rest = rest.dropFirst(7 - blanks)
        }
        return weeks
    }
}

struct CalendarWeek: Identifiable, Equatable {
    let leadingBlanks: Int
    let days: [CalendarDay]

    var id: Date? { days.first?.id }
}

struct CalendarDay: Identifiable, Equatable {
    let date: Date
    let number: Int
    let isToday: Bool
    /// The workouts started that day, earliest first.
    let workouts: [WorkoutSummary]

    var id: Date { date }
}
