import SwiftUI

/// The exercises of a workout the coach suggests.
struct PlannedExerciseList: View {
    let title: LocalizedStringKey?
    let exercises: [PlannedExercise]
    /// Marks what's different from this, so that a change the user didn't ask for stands out.
    /// Nil for the old plan itself.
    let before: [PlannedExercise]?
    let viewModel: CoachViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            if let title {
                Text(title).font(.subheadline.bold()).foregroundStyle(.secondary)
            }
            ForEach(exercises, id: \.name) { exercise in
                let isChanged = before.map { !$0.contains(exercise) } ?? false
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
                        Text("\(exercise.name), ^[\(exercise.setCount) set](inflect: true)")
                            .bold(isChanged)
                        if isChanged {
                            Image(systemName: "pencil").accessibilityLabel("Changed")
                        }
                    }
                    if before != nil, let missing = viewModel.missingEquipment(for: exercise.name) {
                        NeedsEquipmentLabel(equipment: missing)
                    }
                }
            }
        }
    }
}
