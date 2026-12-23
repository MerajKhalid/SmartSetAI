import Charts
import SwiftUI

extension View {
    /// Dates below a chart: days for a short time, months for a long one.
    func dateAxis(over domain: ClosedRange<Date>, color: Color) -> some View {
        let length = domain.upperBound.timeIntervalSince(domain.lowerBound)
        let format: Date.FormatStyle = length > 200 * 86_400
            ? .dateTime.month(.abbreviated).year(.twoDigits)
            : .dateTime.month(.abbreviated).day()
        return chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { mark in
                // Labels sit to the right of their mark, so one near the edge would be cut off.
                if let date = mark.as(Date.self),
                   date.timeIntervalSince(domain.lowerBound) < length * 0.85 {
                    AxisValueLabel(format: format).foregroundStyle(color).font(.caption)
                }
            }
        }
    }
}

extension [ChartPoint] {
    func nearest(to date: Date) -> ChartPoint? {
        self.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }
}
