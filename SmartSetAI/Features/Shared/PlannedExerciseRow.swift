import SwiftUI

/// An exercise in a workout that hasn't been started, with its number of sets.
struct PlannedExerciseRow: View {
    let exercise: PlannedExercise
    /// Set when the user doesn't have what it needs.
    var missing: Equipment?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.l) {
                Text(exercise.name).font(.headline)
                Spacer(minLength: 0)
                StatBlock(
                    value: exercise.setCount.formatted(),
                    label: exercise.setCount == 1 ? "set" : "sets", font: .figure
                )
                .fixedSize()
            }
            if let missing { NeedsEquipmentLabel(equipment: missing) }
        }
    }
}
