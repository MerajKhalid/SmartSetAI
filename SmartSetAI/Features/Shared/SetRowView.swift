import SwiftUI

struct SetRowView: View {
    let row: SetRow
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowingFigures {
                // Body weight exercises have no weight to show.
                if row.weightKg > 0 {
                    StatBlock(value: unit.number(kg: row.weightKg), label: unit.rawValue, font: .figure)
                }
                StatBlock(
                    value: row.reps.formatted(), label: row.reps == 1 ? "rep" : "reps", font: .figure
                )
            }
            if let formText = row.formText {
                Text(formText).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
