import SwiftUI

struct SetRowView: View {
    let row: SetRow
    let unit: WeightUnit

    var body: some View {
        HStack {
            Text("\(unit.format(kg: row.weightKg)) × \(row.reps)")
            Spacer()
            if let difficulty = row.lastRepDifficulty {
                Text("Last rep \(difficulty)/10")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
