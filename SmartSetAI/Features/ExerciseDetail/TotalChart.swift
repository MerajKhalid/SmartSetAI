import Charts
import SwiftUI

/// How much was done in each day, week or month, as bars. Touch it to read one.
struct TotalChart: View {
    let title: LocalizedStringKey
    /// What the total means, such as "Weight × reps, added up."
    let explanation: LocalizedStringKey
    /// Oldest first, and never empty.
    let bars: [ChartPoint]
    let period: BarPeriod
    let unit: String
    @State private var selectedDate: Date?
    @State private var plotWidth = 300.0
    @Environment(\.calendar) private var calendar

    /// The bar nearest the finger, or the latest one when not touching.
    private var shown: ChartPoint? {
        guard let selectedDate else { return bars.last }
        // Compared with the middles, because that's where the bars are drawn.
        return bars.min {
            abs(middle(of: $0).timeIntervalSince(selectedDate))
                < abs(middle(of: $1).timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(title).font(.headline)
                if let shown {
                    StatBlock(
                        value: shown.amount.formatted(.number.precision(.fractionLength(0))),
                        label: unit, font: .figure
                    )
                    Text(name(of: shown)).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            chart
            Text(explanation).font(.footnote).foregroundStyle(.secondary)
        }
        .card()
    }

    private var chart: some View {
        Chart(bars) { bar in
            BarMark(
                x: .value(title, middle(of: bar)), y: .value(unit, bar.amount),
                width: .fixed(barWidth)
            )
            .clipShape(.rect(topLeadingRadius: 4, topTrailingRadius: 4))
            // Fades the others while touching, rather than using a second color.
            .foregroundStyle(.accent.opacity(selectedDate == nil || bar == shown ? 1 : 0.35))
            .accessibilityLabel(name(of: bar))
            .accessibilityValue("\(bar.amount.formatted(.number.precision(.fractionLength(0)))) \(unit)")
        }
        // Bars must start at zero to compare fairly.
        .chartYScale(domain: 0...max((bars.map(\.amount).max() ?? 0) * 1.1, 1))
        .chartXScale(domain: xDomain)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                // "10K" rather than "10,000", to leave room for the bars.
                AxisValueLabel(format: FloatingPointFormatStyle<Double>.number.notation(.compactName))
                    .font(.caption)
            }
        }
        .dateAxis(over: xDomain, color: .secondary)
        .chartXSelection(value: $selectedDate)
        .chartPlotStyle { plot in
            plot.onGeometryChange(for: Double.self) { $0.size.width } action: { plotWidth = $0 }
        }
        .frame(height: 160)
        // Larger labels would overlap. The number above the chart still grows.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    /// Leaves air between bars however many there are.
    private var barWidth: Double {
        let slots = xDomain.upperBound.timeIntervalSince(xDomain.lowerBound) / slotLength
        return min(max(plotWidth / slots * 0.7, 3), 24)
    }

    private var slotLength: TimeInterval {
        switch period {
        case .day: 86_400
        case .week: 7 * 86_400
        case .month: 30.4 * 86_400
        }
    }

    private func middle(of bar: ChartPoint) -> Date {
        guard let slot = calendar.dateInterval(of: period.component, for: bar.date) else {
            return bar.date
        }
        return slot.start.addingTimeInterval(slot.duration / 2)
    }

    /// At least five slots wide, so a single bar doesn't fill the chart.
    private var xDomain: ClosedRange<Date> {
        let first = bars.first?.date ?? .now
        let last = (bars.last?.date ?? .now).addingTimeInterval(slotLength)
        let missing = max(5 * slotLength - last.timeIntervalSince(first), 0)
        return first.addingTimeInterval(-missing / 2)...last.addingTimeInterval(missing / 2)
    }

    private func name(of bar: ChartPoint) -> String {
        switch period {
        case .day: bar.date.formatted(.dateTime.month().day().year())
        case .week: "Week of \(bar.date.formatted(.dateTime.month().day().year()))"
        case .month: bar.date.formatted(.dateTime.month(.wide).year())
        }
    }
}
