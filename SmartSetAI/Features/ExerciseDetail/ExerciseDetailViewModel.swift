import Foundation
import Observation

/// One exercise's totals for one day.
struct DayStat: Identifiable, Equatable {
    let day: Date
    let heaviestKg: Double
    /// Weight × reps, added up over the day's sets.
    let volumeKg: Double

    var id: Date { day }
}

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
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let calendar: Calendar

    init(
        repository: any WorkoutRepository, exercise: ExerciseLink, calendar: Calendar = .current
    ) {
        self.repository = repository
        self.exercise = exercise
        self.calendar = calendar
    }

    func load() {
        do {
            let rows = try repository.sets(forExercise: exercise.id).map(SetRow.init)
            let byDay = Dictionary(grouping: rows) { calendar.startOfDay(for: $0.date) }
                .sorted { $0.key < $1.key }
            stats = byDay.map { day, rows in
                DayStat(
                    day: day,
                    heaviestKg: rows.map(\.weightKg).max() ?? 0,
                    volumeKg: rows.reduce(0) { $0 + $1.weightKg * Double($1.reps) }
                )
            }
            days = byDay.reversed().map { DayOfSets(day: $0.key, rows: $0.value) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
