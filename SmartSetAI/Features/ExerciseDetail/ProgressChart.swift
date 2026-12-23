import Charts
import SwiftUI

/// A single-measure chart over time. Touch it to read a day's value.
struct ProgressChart: View {
    enum Style { case line, bar }

    let title: String
    let stats: [DayStat]
    let value: KeyPath<DayStat, Double>
    let unit: WeightUnit
    let style: Style
    var maxDecimals = 2

    @State private var selectedDate: Date?

    /// The day nearest the finger, or the latest day when not touching.
    private var shownStat: DayStat? {
        guard let selectedDate else { return stats.last }
        return stats.min {
            abs($0.day.timeIntervalSince(selectedDate)) < abs($1.day.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            if let shownStat {
                HStack(alignment: .firstTextBaseline) {
                    Text(unit.format(kg: shownStat[keyPath: value], maxDecimals: maxDecimals)).font(.title2.bold())
                    Text(shownStat.day, format: .dateTime.month().day().year())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Chart {
                ForEach(stats) { stat in
                    let amount = unit.fromKg(stat[keyPath: value])
                    switch style {
                    case .line:
                        LineMark(x: .value("Day", stat.day), y: .value(title, amount))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                        PointMark(x: .value("Day", stat.day), y: .value(title, amount))
                            .symbolSize(64)
                    case .bar:
                        BarMark(
                            x: .value("Day", stat.day, unit: .day),
                            y: .value(title, amount),
                            width: .fixed(10)
                        )
                        .cornerRadius(4)
                    }
                }
                if selectedDate != nil, let shownStat {
                    RuleMark(x: .value("Day", shownStat.day, unit: style == .bar ? .day : .second))
                        .foregroundStyle(.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 1))
                }
            }
            .foregroundStyle(.accent)
            .chartYScale(domain: yDomain)
            .chartXScale(domain: xDomain)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { mark in
                    AxisGridLine()
                    if let date = mark.as(Date.self), hasRoomForLabel(at: date) {
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
            }
            .chartXSelection(value: $selectedDate)
            .frame(height: 180)
        }
        .padding(.vertical, 8)
    }

    /// Labels sit to the right of their line, so one near the right edge would be cut off.
    private func hasRoomForLabel(at date: Date) -> Bool {
        let width = xDomain.upperBound.timeIntervalSince(xDomain.lowerBound)
        return date.timeIntervalSince(xDomain.lowerBound) < width * 0.85
    }

    /// Bars must start at zero to compare fairly; lines read better zoomed in.
    private var yDomain: ClosedRange<Double> {
        let amounts = stats.map { unit.fromKg($0[keyPath: value]) }
        let highest = amounts.max() ?? 0
        let lowest = style == .bar ? 0 : amounts.min() ?? 0
        // The minimum padding gives a scale even when every value is the same.
        let padding = max((highest - lowest) * 0.1, 5)
        return max(0, style == .bar ? 0 : lowest - padding)...(highest + padding)
    }

    /// Pads both ends by a day, so edge marks aren't clipped and a single day still has width.
    private var xDomain: ClosedRange<Date> {
        let day: TimeInterval = 86_400
        let first = stats.first?.day ?? .now
        let last = stats.last?.day ?? .now
        return first.addingTimeInterval(-day)...last.addingTimeInterval(2 * day)
    }
}
