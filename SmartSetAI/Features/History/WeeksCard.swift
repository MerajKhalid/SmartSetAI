import Charts
import SwiftUI

/// History's main card: how many workouts were done in each of the last weeks.
struct WeeksCard: View {
    /// Oldest first. The last one is this week.
    let weeks: [WeekStat]
    @State private var selectedStart: String?

    private var shown: WeekStat? {
        weeks.first { key($0) == selectedStart } ?? weeks.last
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            if let shown {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(shown == weeks.last ? "This week" : "Week of \(key(shown))").font(.headline)
                    StatBlock(
                        value: shown.count.formatted(),
                        label: shown.count == 1 ? "workout" : "workouts",
                        labelColor: .white.opacity(0.85)
                    )
                }
            }
            Chart(weeks) { week in
                BarMark(
                    x: .value("Week", key(week)), y: .value("Workouts", week.count),
                    width: .fixed(20)
                )
                .clipShape(.rect(topLeadingRadius: 4, topTrailingRadius: 4))
                .foregroundStyle(.white.opacity(week == shown ? 1 : 0.45))
                .accessibilityLabel("Week of \(key(week))")
                .accessibilityValue("^[\(week.count) workout](inflect: true)")
            }
            .chartYScale(domain: 0...max(weeks.map(\.count).max() ?? 0, 3))
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { mark in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(.white.opacity(0.15))
                    // Half a workout makes no sense.
                    if let count = mark.as(Double.self), count == count.rounded() {
                        AxisValueLabel().foregroundStyle(.white.opacity(0.85)).font(.caption)
                    }
                }
            }
            .chartXAxis {
                // Every other week, so the dates have room.
                AxisMarks(values: weeks.enumerated().filter { $0.offset % 2 == 1 }.map { key($0.element) }) { mark in
                    AxisValueLabel {
                        Text(mark.as(String.self) ?? "").fixedSize()
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .font(.caption)
                }
            }
            .chartXSelection(value: $selectedStart)
            .frame(height: 120)
            // Larger labels would overlap. The number above the chart still grows.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .heroCard()
    }

    /// Named weeks give each bar an equal slot with its label right below it.
    private func key(_ week: WeekStat) -> String {
        week.start.formatted(.dateTime.month(.abbreviated).day())
    }
}
