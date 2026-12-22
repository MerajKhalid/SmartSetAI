import Foundation
import SwiftData

/// Screens show plain copies like this rather than SwiftData objects. Reading a SwiftData
/// object after it was deleted on another screen can crash the app; a copy can't.
struct SetRow: Identifiable, Equatable {
    let id: PersistentIdentifier
    let weightKg: Double
    let reps: Int
    let lastRepDifficulty: Int?

    init(_ set: ExerciseSet) {
        id = set.persistentModelID
        weightKg = set.weightKg
        reps = set.reps
        lastRepDifficulty = set.lastRepDifficulty
    }
}
