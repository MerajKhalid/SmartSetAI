import SwiftUI

struct WorkoutSummaryRow: View {
    let summary: WorkoutSummary
    let showsDate: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(summary.name).font(.title3.bold())
                if showsDate {
                    Text(summary.startedAt, format: .dateTime.weekday(.wide).month().day())
                        .font(.subheadline.weight(.semibold))
                }
                if !summary.exerciseNames.isEmpty {
                    Text(summary.exerciseNames.formatted(.list(type: .and)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            FlowingFigures {
                StatBlock(
                    value: summary.setCount.formatted(),
                    label: summary.setCount == 1 ? "set" : "sets", font: .figure
                )
                if let minutes = summary.minutesText {
                    StatBlock(value: minutes, label: "min", font: .figure)
                }
            }
        }
        .multilineTextAlignment(.leading)
    }
}
