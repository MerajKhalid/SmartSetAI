import SwiftUI

/// Lists exercises that match the search but are hidden because of their equipment. Each one
/// opens to show alternatives. Shows nothing if there are none.
struct HiddenResultsSection<Alternative: View, Original: View>: View {
    let exercises: [LibraryExercise]
    let available: AvailableEquipment
    let alternatives: (LibraryExercise) -> [LibraryExercise]
    /// The row for one alternative.
    @ViewBuilder let alternative: (LibraryExercise) -> Alternative
    /// The row for using the hidden exercise anyway.
    @ViewBuilder let original: (LibraryExercise) -> Original

    var body: some View {
        if !exercises.isEmpty {
            Section {
                ForEach(exercises) { exercise in
                    HiddenResult(
                        exercise: exercise, available: available, alternatives: alternatives,
                        alternative: alternative, original: original
                    )
                }
            } header: {
                Text("Hidden results")
            } footer: {
                Text("Hidden because of the equipment they use. Tap one to see alternatives.")
            }
        }
    }
}

private struct HiddenResult<Alternative: View, Original: View>: View {
    let exercise: LibraryExercise
    let available: AvailableEquipment
    let alternatives: (LibraryExercise) -> [LibraryExercise]
    let alternative: (LibraryExercise) -> Alternative
    let original: (LibraryExercise) -> Original

    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            // Ranking checks the whole library, so it's done only for opened rows.
            if isExpanded {
                let options = alternatives(exercise)
                if options.isEmpty {
                    Text("Nothing similar works with this equipment.")
                        .foregroundStyle(.secondary)
                }
                ForEach(options) { alternative($0) }
                original(exercise)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                if available[exercise.equipment] {
                    Text("Uses \(exercise.equipment.displayName)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    NeedsEquipmentLabel(equipment: exercise.equipment)
                }
            }
        }
    }
}
