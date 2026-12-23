import Foundation
import Observation

struct DayOfSets: Identifiable, Equatable {
    let day: Date
    let rows: [SetRow]

    var id: Date { day }
}

@Observable
final class ExerciseDetailViewModel {
    let exercise: ExerciseLink
    /// Oldest first, for the charts.
    private(set) var stats: [DayStat] = []
    /// Newest first, for the list.
    private(set) var days: [DayOfSets] = []
    var range = ChartRange.all
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    init(
        repository: any WorkoutRepository, exercise: ExerciseLink, calendar: Calendar = .current,
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.exercise = exercise
        self.calendar = calendar
        self.now = now
    }

    /// False when every set was done with body weight only, so the charts count reps instead.
    var usesWeight: Bool { stats.contains { $0.heaviestKg > 0 } }

    /// The ranges that would show different things. Fewer than two means there's no choice.
    var ranges: [ChartRange] {
        guard let first = stats.first?.day else { return [] }
        return ChartRange.allCases.filter { range in
            // "All" is always there. A shorter one needs older days to leave out.
            range == .all || first < range.start(before: now(), calendar: calendar)
        }
    }

    /// Each day's best: the heaviest weight, or the most reps in one set.
    func best(in unit: WeightUnit) -> [ChartPoint] {
        shownStats.map {
            ChartPoint(
                date: $0.day,
                amount: usesWeight ? unit.fromKg($0.heaviestKg) : Double($0.mostReps)
            )
        }
    }

    /// Weight × reps, or just the reps, added up for each day, week or month.
    func totals(in unit: WeightUnit) -> (period: BarPeriod, bars: [ChartPoint]) {
        let points = shownStats.map {
            ChartPoint(
                date: $0.day,
                amount: usesWeight ? unit.fromKg($0.volumeKg) : Double($0.totalReps)
            )
        }
        guard let first = points.first, let last = points.last else { return (.day, []) }
        let period = BarPeriod(from: first.date, to: last.date, calendar: calendar)
        return (period, period.totals(points, calendar: calendar))
    }

    private var shownStats: [DayStat] {
        let start = range.start(before: now(), calendar: calendar)
        return stats.filter { $0.day >= start }
    }

    func load() {
        do {
            // Uses the workout's date, so a set added to an old workout counts on that day.
            let sets = try repository.completedSets(forExercise: exercise.id)
            let byDay = Dictionary(grouping: sets) {
                calendar.startOfDay(for: $0.session?.date ?? $0.date)
            }
            .mapValues { $0.map { SetRow($0) } }
            .sorted { $0.key < $1.key }
            stats = byDay.map { DayStat(day: $0, rows: $1) }
            days = byDay.reversed().map { DayOfSets(day: $0.key, rows: $0.value) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
