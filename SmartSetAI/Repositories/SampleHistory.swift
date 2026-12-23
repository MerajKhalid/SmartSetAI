#if DEBUG
import Foundation
import SwiftData

/// Made-up workouts for UI tests and pictures, as charts need months of history.
enum SampleHistory {
    static let launchArgument = "-sampleHistory"

    /// Five months of two workouts a week, getting slowly stronger.
    static func add(to repository: any WorkoutRepository, now: Date = .now) throws {
        let calendar = Calendar.current
        let evening = calendar.startOfDay(for: now).addingTimeInterval(18 * 3600)
        // For the calendar: a workout last year, and later on a second one on the same day.
        if let lastYear = calendar.date(byAdding: .year, value: -1, to: evening) {
            try log([("Deadlift", 135, 5)], named: "Pull Day", at: lastYear, in: repository)
        }
        for index in 0..<42 {
            let daysAgo = (41 - index) * 7 / 2 + 1
            guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: evening) else { continue }
            // Two steps forward, one back, as real progress goes.
            let step = Double(index / 3 - (index % 7 == 5 ? 2 : 0))
            // A week off, so some bars are missing.
            if (20...21).contains(index) { continue }
            let day = index.isMultiple(of: 2)
                ? [("Barbell Squat", 185 + step * 10, 5), ("Leg Press", 270 + step * 10, 10)]
                : [("Bench Press", 95 + step * 5, 8), ("Pushups", 0, 10 + index / 4)]
            if index == 41 {
                try log([("Plank", 0, 1)], named: "Core", at: date - 10 * 3600, in: repository)
            }
            try log(day, named: index.isMultiple(of: 2) ? "Leg Day" : "Push Day", at: date, in: repository)
        }
    }

    private static func log(
        _ exercises: [(name: String, lb: Double, reps: Int)], named name: String, at date: Date,
        in repository: any WorkoutRepository
    ) throws {
        if try !repository.savedWorkouts().contains(where: { $0.name == name }) {
            try repository.saveWorkout(
                id: nil, name: name,
                exercises: exercises.map { PlannedExercise(name: $0.name, setCount: 3) }
            )
        }
        let saved = try repository.savedWorkouts().first { $0.name == name }
        let id = try repository.startWorkout(fromSaved: saved?.persistentModelID, at: date)
        for (entry, exercise) in zip(try repository.workout(id: id)?.sortedEntries ?? [], exercises) {
            for (index, set) in entry.sortedSets.enumerated() {
                try repository.updateSet(
                    id: set.persistentModelID, weightKg: WeightUnit.lb.toKg(exercise.lb),
                    reps: max(exercise.reps - index, 1), isCompleted: true
                )
            }
        }
        let minutes = 41 + exercises.reduce(0) { $0 + $1.reps } % 17
        try repository.finishWorkout(id: id, at: date.addingTimeInterval(Double(minutes) * 60))
    }
}
#endif
