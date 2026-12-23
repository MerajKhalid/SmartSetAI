import SwiftUI

/// A month of the calendar. The days with a workout can be tapped.
struct MonthCard: View {
    let month: CalendarMonth
    let weekdays: [String]
    let zoom: Namespace.ID
    let onOpen: (WorkoutSummary) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            header
            // Not a lazy grid, which gave the card the wrong height at first.
            Grid(horizontalSpacing: 0, verticalSpacing: Theme.Space.xs) {
                GridRow {
                    ForEach(weekdays, id: \.self) { name in
                        Text(name)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                    }
                }
                ForEach(month.weeks) { week in
                    GridRow {
                        if week.leadingBlanks > 0 {
                            Color.clear
                                .gridCellUnsizedAxes([.horizontal, .vertical])
                                .gridCellColumns(week.leadingBlanks)
                                .accessibilityHidden(true)
                        }
                        ForEach(week.days) { day in
                            DayCell(day: day, zoom: zoom, onOpen: onOpen)
                        }
                    }
                }
            }
            // Seven columns have to fit, so these stop growing. The month's name doesn't.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .card()
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                name
                Spacer()
                count
            }
            VStack(alignment: .leading) {
                name
                count
            }
        }
    }

    private var name: some View {
        Text(month.start, format: .dateTime.month(.wide))
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var count: some View {
        if month.workoutCount > 0 {
            Text("^[\(month.workoutCount) workout](inflect: true)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
