import SwiftUI

/// The workout's main card: how long it has taken and how much is done.
struct WorkoutHeader: View {
    let summary: WorkoutSummary
    let isActive: Bool
    let completed: Int
    let total: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Kept short, so the keyboard and the rest timer leave room for the sets.
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    time
                    Spacer()
                    progress
                }
                VStack(alignment: .leading) {
                    time
                    progress
                }
            }
            if total > 0 {
                ProgressView(value: Double(completed), total: Double(total))
                    .tint(.white)
                    .scaleEffect(y: 1.5)
                    .accessibilityHidden(true)
            }
        }
        .animation(reduceMotion ? nil : .snappy, value: completed)
        .heroCard(padding: Theme.Space.l)
    }

    @ViewBuilder
    private var time: some View {
        if isActive {
            WorkoutTimer(startedAt: summary.startedAt, color: .white)
                .heroTitleStyle()
                .fixedSize()
        } else {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(summary.startedAt, format: dateFormat).heroTitleStyle()
                if let duration = summary.durationText { Text(duration).font(.headline) }
            }
        }
    }

    /// The year only when it isn't this one, to fit on one line.
    private var dateFormat: Date.FormatStyle {
        let isThisYear = Calendar.current.isDate(summary.startedAt, equalTo: .now, toGranularity: .year)
        return isThisYear ? .dateTime.month().day() : .dateTime.month().day().year()
    }

    private var progress: some View {
        Text(total == 0 ? "No sets yet" : "\(completed) of \(total) sets done")
            .font(.headline)
            .contentTransition(.numericText())
    }
}
