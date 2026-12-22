import Foundation
import SwiftData

struct SavedWorkoutSummary: Identifiable, Equatable {
    let id: PersistentIdentifier
    let name: String
    let exercises: [PlannedExercise]

    init(_ saved: SavedWorkout) {
        id = saved.persistentModelID
        name = saved.name
        exercises = saved.sortedItems.compactMap { item in
            item.exercise.map { PlannedExercise(name: $0.name, setCount: item.setCount) }
        }
    }
}
