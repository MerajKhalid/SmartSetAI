import Foundation

struct CalendarWeek: Identifiable, Equatable {
    let leadingBlanks: Int
    let days: [CalendarDay]

    var id: Date? { days.first?.id }
}
