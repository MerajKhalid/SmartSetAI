import Foundation
import SwiftData

/// Screens show these plain copies rather than SwiftData objects. Reading a SwiftData object
/// after it was deleted on another screen can crash the app; a copy can't.
struct SetRow: Identifiable, Equatable {
    let id: PersistentIdentifier
    let weightKg: Double
    let reps: Int
    let lastRepDifficulty: Int?
    let date: Date

    init(_ set: ExerciseSet) {
        id = set.persistentModelID
        weightKg = set.weightKg
        reps = set.reps
        lastRepDifficulty = set.lastRepDifficulty
        date = set.date
    }
}

struct ExerciseGroup: Identifiable, Equatable {
    let id: PersistentIdentifier
    let name: String
    var rows: [SetRow]

    /// Groups sets by exercise, in the order the exercises were first done.
    static func make(from sets: [ExerciseSet]) -> [ExerciseGroup] {
        var groups: [ExerciseGroup] = []
        for set in sets.sorted(by: { $0.date < $1.date }) {
            guard let exercise = set.exercise else { continue }
            let row = SetRow(set)
            if let index = groups.firstIndex(where: { $0.id == exercise.persistentModelID }) {
                groups[index].rows.append(row)
            } else {
                groups.append(
                    ExerciseGroup(id: exercise.persistentModelID, name: exercise.name, rows: [row])
                )
            }
        }
        return groups
    }
}
