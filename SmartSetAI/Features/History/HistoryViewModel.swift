import Foundation
import Observation

@Observable
final class HistoryViewModel {
    /// Finished workouts, newest first.
    private(set) var workouts: [WorkoutSummary] = []
    /// The years to choose from, newest first.
    private(set) var years: [Int] = []
    /// The chosen year's months, newest first.
    private(set) var months: [CalendarMonth] = []
    var year: Int {
        didSet { if year != oldValue { months = makeMonths() } }
    }
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(
        repository: any WorkoutRepository, calendar: Calendar = .current,
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
        year = calendar.component(.year, from: now())
    }

    /// Short names of the weekdays, starting with the first day of the user's week.
    var weekdays: [String] {
        let names = calendar.shortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(names[first...] + names[..<first])
    }

    func load() {
        do {
            workouts = try repository.workouts().filter { !$0.isActive }.map { WorkoutSummary($0) }
            let thisYear = calendar.component(.year, from: now())
            let used = workouts.map { calendar.component(.year, from: $0.startedAt) }
            years = Set(used + [thisYear]).sorted(by: >)
            // The chosen year's last workout may have been deleted.
            if !years.contains(year) { year = thisYear }
            months = makeMonths()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Leaves out the months before the first workout, and those still to come.
    private func makeMonths() -> [CalendarMonth] {
        let dates = workouts.map(\.startedAt) + [now()]
        guard let first = dates.min(), let last = dates.max() else { return [] }
        let byDay = Dictionary(grouping: workouts) { calendar.startOfDay(for: $0.startedAt) }
        return (1...12).reversed().compactMap { number in
            guard let start = calendar.date(from: DateComponents(year: year, month: number)),
                  let month = calendar.dateInterval(of: .month, for: start),
                  month.end > first, month.start <= last
            else { return nil }
            return makeMonth(startingAt: month.start, workouts: byDay)
        }
    }

    private func makeMonth(
        startingAt start: Date, workouts: [Date: [WorkoutSummary]]
    ) -> CalendarMonth? {
        guard let numbers = calendar.range(of: .day, in: .month, for: start) else { return nil }
        let weekday = calendar.component(.weekday, from: start)
        return CalendarMonth(
            start: start,
            leadingBlanks: (weekday - calendar.firstWeekday + 7) % 7,
            days: numbers.compactMap { number in
                calendar.date(byAdding: .day, value: number - 1, to: start).map { date in
                    let date = calendar.startOfDay(for: date)
                    return CalendarDay(
                        date: date, number: number,
                        isToday: calendar.isDate(date, inSameDayAs: now()),
                        workouts: (workouts[date] ?? []).sorted { $0.startedAt < $1.startedAt }
                    )
                }
            }
        )
    }
}
