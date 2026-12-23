import SwiftUI

/// Every set of an exercise from one day. The numbers behind the charts.
struct DayCard: View {
    let day: DayOfSets
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text(day.day, format: .dateTime.weekday(.wide).month().day().year())
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(day.rows) { SetRowView(row: $0, unit: unit) }
        }
        .card()
    }
}
