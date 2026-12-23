import SwiftUI

struct SetRowView: View {
    let row: SetRow
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading) {
            Text("\(unit.format(kg: row.weightKg)) × \(row.reps)")
            if let formText = row.formText {
                Text(formText).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
