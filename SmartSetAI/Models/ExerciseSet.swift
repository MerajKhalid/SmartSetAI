import Foundation
import SwiftData

@Model
final class ExerciseSet {
    /// Always kilograms, whatever unit is on screen, so switching units never changes history.
    var weightKg: Double
    var reps: Int
    var date: Date
    var order: Int = 0
    /// False for a planned set that hasn't been done yet. Only completed sets count in charts.
    var isCompleted: Bool = true
    /// From the camera form check, 0 to 100. Nil when the set wasn't checked, like the two below.
    var formScore: Int?
    var shallowReps: Int?
    var cavedReps: Int?

    var exercise: Exercise?
    var session: WorkoutSession?

    init(weightKg: Double, reps: Int, order: Int, isCompleted: Bool, date: Date = .now) {
        self.weightKg = weightKg
        self.reps = reps
        self.order = order
        self.isCompleted = isCompleted
        self.date = date
    }

    /// For example "Form 88 · 2 shallow". Nil when the set wasn't checked.
    var formText: String? {
        formScore.map {
            FormText.summary(score: $0, shallowReps: shallowReps ?? 0, cavedReps: cavedReps ?? 0)
        }
    }
}
