import SwiftUI

struct LibraryExerciseRow: View {
    let exercise: LibraryExercise
    let available: AvailableEquipment

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(exercise.name).font(.headline)
            Text(exercise.musclesText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !available[exercise.equipment] {
                NeedsEquipmentLabel(equipment: exercise.equipment)
            }
        }
    }
}
