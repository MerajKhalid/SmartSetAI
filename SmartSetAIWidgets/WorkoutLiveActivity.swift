import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack {
                VStack(alignment: .leading) {
                    Text(context.attributes.name).font(.subheadline).foregroundStyle(.secondary)
                    ActivityStatus(context: context)
                }
                Spacer()
                if context.isResting { RestButtons() }
            }
            .padding()
            .widgetURL(AppLink.continueWorkout.url)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.name).font(.subheadline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        ActivityStatus(context: context)
                        Spacer()
                        if context.isResting { RestButtons() }
                    }
                }
            } compactLeading: {
                Image(systemName: context.isResting ? "timer" : "dumbbell.fill")
                    .foregroundStyle(.accent)
            } compactTrailing: {
                ActivityClock(context: context)
                    // A timer otherwise takes all the width it can get.
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: context.isResting ? "timer" : "dumbbell.fill")
                    .foregroundStyle(.accent)
            }
            .widgetURL(AppLink.continueWorkout.url)
        }
    }
}

private extension ActivityViewContext<WorkoutActivityAttributes> {
    /// The app marks the activity as stale from the end of the rest, because it may be paused
    /// then and unable to update it.
    var isResting: Bool { state.rest != nil && !isStale }
}

/// The time left to rest, or else how long the workout has taken.
private struct ActivityClock: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>

    var body: some View {
        Group {
            if let rest = context.state.rest, context.isResting {
                Text(timerInterval: rest, countsDown: true)
            } else {
                Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
            }
        }
        .monospacedDigit()
    }
}

private struct ActivityStatus: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>

    var body: some View {
        VStack(alignment: .leading) {
            Text(title).font(.headline)
            ActivityClock(context: context).font(.title.bold())
        }
    }

    private var title: String {
        if context.isResting { return "Rest" }
        return context.state.rest == nil ? "Workout time" : "Time for your next set"
    }
}

private struct RestButtons: View {
    var body: some View {
        HStack {
            Button("+\(LengthenRestIntent.seconds)s", intent: LengthenRestIntent())
                .accessibilityLabel("Lengthen rest by \(LengthenRestIntent.seconds) seconds")
            Button("Skip", intent: SkipRestIntent())
                .accessibilityLabel("Skip rest")
        }
        .buttonStyle(.bordered)
    }
}
