import Foundation
import Observation

@Observable
final class HistoryViewModel {
    /// Finished workouts, newest first.
    private(set) var workouts: [WorkoutSummary] = []
    /// The same workouts, newest month first.
    private(set) var months: [WorkoutMonth] = []
    /// The last eight weeks, oldest first. The last one is this week.
    private(set) var weeks: [WeekStat] = []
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
    }

    func load() {
        do {
            workouts = try repository.workouts().filter { !$0.isActive }.map { WorkoutSummary($0) }
            months = Dictionary(grouping: workouts) { start(of: .month, for: $0.startedAt) }
                .map { WorkoutMonth(start: $0, workouts: $1) }
                .sorted { $0.start > $1.start }
            weeks = countByWeek()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func countByWeek() -> [WeekStat] {
        let counts = Dictionary(grouping: workouts) { start(of: .weekOfYear, for: $0.startedAt) }
            .mapValues(\.count)
        return (0..<8).reversed().compactMap { weeksAgo in
            calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: now()).map {
                let start = start(of: .weekOfYear, for: $0)
                return WeekStat(start: start, count: counts[start] ?? 0)
            }
        }
    }

    private func start(of period: Calendar.Component, for date: Date) -> Date {
        calendar.dateInterval(of: period, for: date)?.start ?? date
    }
}
