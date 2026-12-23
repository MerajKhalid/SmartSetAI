import Foundation

/// One exercise's totals for one day.
struct DayStat: Identifiable, Equatable {
    let day: Date
    let heaviestKg: Double
    /// Weight × reps, added up over the day's sets.
    let volumeKg: Double
    let mostReps: Int
    let totalReps: Int

    var id: Date { day }

    init(day: Date, rows: [SetRow]) {
        self.day = day
        heaviestKg = rows.map(\.weightKg).max() ?? 0
        volumeKg = rows.reduce(0) { $0 + $1.weightKg * Double($1.reps) }
        mostReps = rows.map(\.reps).max() ?? 0
        totalReps = rows.reduce(0) { $0 + $1.reps }
    }
}

/// One mark in a chart, in the unit on screen.
struct ChartPoint: Identifiable, Equatable {
    let date: Date
    let amount: Double

    var id: Date { date }
}

/// How far back the charts go.
enum ChartRange: CaseIterable, Identifiable {
    case threeMonths, year, all

    var id: Self { self }

    var title: String {
        switch self {
        case .threeMonths: "3 months"
        case .year: "1 year"
        case .all: "All"
        }
    }

    func start(before now: Date, calendar: Calendar) -> Date {
        switch self {
        case .threeMonths: calendar.date(byAdding: .month, value: -3, to: now) ?? .distantPast
        case .year: calendar.date(byAdding: .year, value: -1, to: now) ?? .distantPast
        case .all: .distantPast
        }
    }
}

/// How much time one bar covers. A bar for each day of a whole year would be too thin to read.
enum BarPeriod: Equatable {
    case day, week, month

    var component: Calendar.Component {
        switch self {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        }
    }

    init(from first: Date, to last: Date, calendar: Calendar) {
        let days = calendar.dateComponents([.day], from: first, to: last).day ?? 0
        self = days <= 31 ? .day : days <= 183 ? .week : .month
    }

    /// Adds up the amounts within each period. Periods without any are left out.
    func totals(_ points: [ChartPoint], calendar: Calendar) -> [ChartPoint] {
        Dictionary(grouping: points) {
            calendar.dateInterval(of: component, for: $0.date)?.start ?? $0.date
        }
        .map { start, points in
            ChartPoint(date: start, amount: points.reduce(0) { $0 + $1.amount })
        }
        .sorted { $0.date < $1.date }
    }
}
