import Foundation
import SwiftData

@Model
final class ExerciseSet {
    /// Always kilograms, whatever unit is on screen, so switching units never changes history.
    var weightKg: Double
    var reps: Int
    /// How hard the last rep felt, 1–10 (10 = no more reps possible). Nil when skipped.
    var lastRepDifficulty: Int?
    var date: Date
    var order: Int = 0
    /// False for a planned set that hasn't been done yet. Only completed sets count in charts.
    var isCompleted: Bool = true

    var exercise: Exercise?
    var session: WorkoutSession?

    init(weightKg: Double, reps: Int, order: Int, isCompleted: Bool, date: Date = .now) {
        self.weightKg = weightKg
        self.reps = reps
        self.order = order
        self.isCompleted = isCompleted
        self.date = date
    }
}
