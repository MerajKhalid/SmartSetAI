import SwiftUI

struct SetRowView: View {
    let row: SetRow
    let unit: WeightUnit

    var body: some View {
        Text("\(unit.format(kg: row.weightKg)) × \(row.reps)")
    }
}
