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

    var exercise: Exercise?
    var session: WorkoutSession?

    init(weightKg: Double, reps: Int, lastRepDifficulty: Int? = nil, date: Date = .now) {
        self.weightKg = weightKg
        self.reps = reps
        self.lastRepDifficulty = lastRepDifficulty
        self.date = date
    }
}
