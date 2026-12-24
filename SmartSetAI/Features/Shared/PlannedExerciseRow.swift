import SwiftUI

/// An exercise in a workout that hasn't been started, with its number of sets.
struct PlannedExerciseRow: View {
    let exercise: PlannedExercise
    /// Set when the user doesn't have what it needs.
    var missing: Equipment?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            // Side by side, large words would break apart.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.Space.l))
            layout {
                Text(exercise.name).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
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
