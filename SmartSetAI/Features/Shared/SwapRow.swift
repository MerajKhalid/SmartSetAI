import SwiftUI

/// Warns that an exercise needs missing equipment, and offers substitutes.
struct SwapRow: View {
    let exerciseName: String
    let suggestion: SwapSuggestion
    let onSwap: (String) -> Void

    var body: some View {
        HStack {
            NeedsEquipmentLabel(equipment: suggestion.missing)
            Spacer()
            if suggestion.options.isEmpty {
                Text("No substitutes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Menu("Swap") {
                    ForEach(suggestion.options, id: \.self) { name in
                        Button(name) { onSwap(name) }
                    }
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Swap \(exerciseName)")
            }
        }
    }
}
