import SwiftUI

struct DayCell: View {
    let day: CalendarDay
    let zoom: Namespace.ID
    let onOpen: (WorkoutSummary) -> Void

    var body: some View {
        if day.workouts.isEmpty {
            number
                .foregroundStyle(day.isToday ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .background {
                    if day.isToday { circle.stroke(.accent, lineWidth: 2) }
                }
                // VoiceOver goes from one workout to the next, not through every day.
                .accessibilityHidden(true)
        } else if day.workouts.count == 1 {
            Button { onOpen(day.workouts[0]) } label: { filled }
                .buttonStyle(.card)
                .accessibilityLabel(label)
                .accessibilityIdentifier("workoutDay")
        } else {
            Menu {
                ForEach(day.workouts) { workout in
                    Button { onOpen(workout) } label: {
                        Text(workout.name)
                        Text(workout.startedAt, format: .dateTime.hour().minute())
                    }
                }
            } label: { filled }
                .accessibilityLabel(label)
                .accessibilityIdentifier("workoutDay")
        }
    }

    private var filled: some View {
        number
            .fontWeight(.bold)
            .foregroundStyle(.onAccent)
            .background {
                // One circle per workout, on top of each other, so each can grow into its screen.
                ForEach(day.workouts) { workout in
                    circle.fill(.accent).zoomSource(id: workout.id, in: zoom)
                }
            }
            .overlay(alignment: .bottom) {
                if day.workouts.count > 1 {
                    HStack(spacing: 3) {
                        ForEach(day.workouts.prefix(3)) { _ in
                            Circle().fill(.onAccent).frame(width: 4, height: 4)
                        }
                    }
                    .padding(.bottom, Theme.Space.s)
                }
            }
    }

    private var number: some View {
        Text(day.number, format: .number)
            .monospacedDigit()
            .frame(maxWidth: .infinity, minHeight: Theme.minTapSize)
            .contentShape(.rect)
    }

    private var circle: some Shape { Circle().inset(by: 1) }

    private var label: String {
        let date = day.date.formatted(.dateTime.weekday(.wide).month(.wide).day())
        return "\(date), \(day.workouts.map(\.name).formatted(.list(type: .and)))"
    }
}
