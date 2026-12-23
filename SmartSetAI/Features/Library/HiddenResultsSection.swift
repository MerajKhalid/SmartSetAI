import SwiftUI

/// Lists exercises that match the search but are hidden because they need missing
/// equipment. Each one opens to show alternatives. Shows nothing if there are none.
struct HiddenResultsSection<Alternative: View, Original: View>: View {
    let exercises: [LibraryExercise]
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
                        exercise: exercise, alternatives: alternatives,
                        alternative: alternative, original: original
                    )
                }
            } header: {
                SectionHeader("Hidden results")
            } footer: {
                SectionFooter("These need equipment you don't have. Tap one to see alternatives.")
            }
        }
    }
}

private struct HiddenResult<Alternative: View, Original: View>: View {
    let exercise: LibraryExercise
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
                    Text("Nothing similar works with the equipment you have.")
                        .foregroundStyle(.secondary)
                }
                ForEach(options) { alternative($0) }
                original(exercise)
            }
        } label: {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(exercise.name).font(.headline)
                NeedsEquipmentLabel(equipment: exercise.equipment)
            }
        }
    }
}
