import SwiftUI
import WidgetKit

/// The time left to rest, or else how long the workout has taken.
struct ActivityClock: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>

    var body: some View {
        if let rest = context.state.rest, context.isResting {
            Text(timerInterval: rest, countsDown: true).lineLimit(1)
        } else {
            Text(timerInterval: context.attributes.startedAt...Date.distantFuture, countsDown: false)
                .lineLimit(1)
        }
    }
}
