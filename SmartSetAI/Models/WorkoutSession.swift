import Foundation
import SwiftData

/// All the sets logged on one calendar day.
@Model
final class WorkoutSession {
    /// Always the start of the day, so a day can be looked up by exact match.
    var date: Date

    @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.session)
    var sets: [ExerciseSet] = []

    init(date: Date) {
        self.date = date
    }
}
