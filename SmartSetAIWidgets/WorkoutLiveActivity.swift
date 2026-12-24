import ActivityKit
import SwiftUI
import WidgetKit

/// The workout on the Lock Screen and in the Dynamic Island.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            ActivityPanel(context: context)
                .padding(Theme.Space.l)
                .foregroundStyle(.white)
                // Dark in light mode too, like the rest timer in the app.
                .environment(\.colorScheme, .dark)
                .activityBackgroundTint(.ink)
                .activitySystemActionForegroundColor(.white)
                .widgetURL(AppLink.continueWorkout.url)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) { ActivityPanel(context: context) }
            } compactLeading: {
                ActivitySymbol(isResting: context.isResting)
            } compactTrailing: {
                ActivityClock(context: context)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(context.isResting ? AnyShapeStyle(.accent) : AnyShapeStyle(.white))
                    // A timer otherwise takes all the width it can get.
                    .frame(maxWidth: 52)
            } minimal: {
                if let rest = context.state.rest, context.isResting {
                    RestProgress(rest: rest).progressViewStyle(.circular)
                } else {
                    ActivitySymbol(isResting: false)
                }
            }
            .keylineTint(.accent)
            .widgetURL(AppLink.continueWorkout.url)
        }
    }
}

extension ActivityViewContext<WorkoutActivityAttributes> {
    /// The app marks the activity as stale from the end of the rest, because it may be paused
    /// then and unable to update it.
    var isResting: Bool { state.rest != nil && !isStale }
}

#Preview(as: .content, using: WorkoutActivityAttributes(name: "Push Day", startedAt: .now)) {
    WorkoutLiveActivity()
} contentStates: {
    WorkoutActivityAttributes.ContentState(rest: nil)
    WorkoutActivityAttributes.ContentState(rest: Date.now...Date.now.addingTimeInterval(90))
}
