import Charts
import SwiftUI

/// The screen's main card: the best set of each day as a line. Touch it to read a day.
struct BestChart: View {
    let title: LocalizedStringKey
    /// Oldest first, and never empty.
    let points: [ChartPoint]
    let unit: String
    @State private var selectedDate: Date?

    /// The day nearest the finger, or the latest day when not touching.
    private var shown: ChartPoint? {
        guard let selectedDate else { return points.last }
        return points.nearest(to: selectedDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(title).font(.headline)
                if let shown {
                    StatBlock(
                        value: shown.amount.formatted(.number.precision(.fractionLength(0...2))),
                        label: unit, labelColor: .white.opacity(0.85)
                    )
                    Text(caption(for: shown))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            chart
        }
        .heroCard()
    }

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                // Starts at the bottom of the scale, which isn't zero.
                AreaMark(
                    x: .value("Day", point.date),
                    yStart: .value("Bottom", yDomain.lowerBound),
                    yEnd: .value(unit, point.amount)
                )
                .foregroundStyle(.white.opacity(0.12))
                .accessibilityHidden(true)
                LineMark(x: .value("Day", point.date), y: .value(unit, point.amount))
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(.white)
            }
            if selectedDate != nil, let shown {
                RuleMark(x: .value("Day", shown.date))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
            ForEach(markedPoints) { point in
                PointMark(x: .value("Day", point.date), y: .value(unit, point.amount))
                    .symbol {
                        // The ring keeps dots apart from the line and each other.
                        Circle()
                            .fill(.white)
                            .stroke(.heroFill, lineWidth: 2)
                            .frame(width: size(of: point), height: size(of: point))
                    }
                    .accessibilityHidden(true)
            }
        }
        .chartYScale(domain: yDomain)
        .chartXScale(domain: xDomain)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(.white.opacity(0.15))
                AxisValueLabel().foregroundStyle(.white.opacity(0.85)).font(.caption)
            }
        }
        .dateAxis(over: xDomain, color: .white.opacity(0.85))
        .chartXSelection(value: $selectedDate)
        .frame(height: 200)
        // Larger labels would overlap. The number above the chart still grows.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    /// With many days, dots would hide the line, so only the shown day gets one.
    private var markedPoints: [ChartPoint] {
        points.count <= 16 ? points : shown.map { [$0] } ?? []
    }

    private func size(of point: ChartPoint) -> CGFloat { point == shown ? 14 : 9 }

    private func caption(for shown: ChartPoint) -> String {
        let day = shown.date.formatted(.dateTime.month().day().year())
        guard selectedDate == nil, let first = points.first, first != shown else { return day }
        let change = shown.amount - first.amount
        let since = first.date.formatted(.dateTime.month().day().year())
        let amount = abs(change).formatted(.number.precision(.fractionLength(0...2)))
        // Allows for tiny differences from converting between pounds and kilograms.
        if abs(change) < 0.01 { return "Same as on \(since)" }
        return "\(change > 0 ? "Up" : "Down") \(amount) \(unit) since \(since)"
    }

    /// Zoomed in, so that small steps can be seen.
    private var yDomain: ClosedRange<Double> {
        let highest = points.map(\.amount).max() ?? 0
        let lowest = points.map(\.amount).min() ?? 0
        // The minimum gives a scale even when every amount is the same.
        let padding = max((highest - lowest) * 0.15, unit == "reps" ? 2 : 5)
        return max(0, lowest - padding)...(highest + padding)
    }

    /// Leaves room for the first and last dot, and gives a single day some width.
    private var xDomain: ClosedRange<Date> {
        let first = points.first?.date ?? .now
        let last = points.last?.date ?? .now
        let padding = max(last.timeIntervalSince(first) * 0.04, 86_400)
        return first.addingTimeInterval(-padding)...last.addingTimeInterval(padding)
    }
}
