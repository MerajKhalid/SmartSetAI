import SwiftUI
import WidgetKit

/// While resting, the same panel as in the app. Otherwise the workout and how long it has taken.
struct ActivityPanel: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>

    var body: some View {
        if let rest = context.state.rest, context.isResting {
            VStack(spacing: Theme.Space.s + Theme.Space.xs) {
                row(title: "Rest", detail: context.attributes.name)
                RestProgress(rest: rest).scaleEffect(y: 1.5)
                RestButtons()
            }
        } else {
            HStack(spacing: Theme.Space.s + Theme.Space.xs) {
                BeeboFigure(pose: .lifting).frame(height: 64).accessibilityHidden(true)
                row(
                    title: context.attributes.name,
                    detail: context.state.rest == nil ? "Workout time" : "Time for your next set"
                )
            }
        }
    }

    private func row(title: String, detail: String) -> some View {
        HStack(spacing: Theme.Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title3.bold()).lineLimit(1)
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
            }
            .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            ActivityClock(context: context)
                // Not the app's largest number, as iOS cuts off anything taller than 160 points.
                .liveFigure(context.isResting ? .largeTitle : .title2)
                .foregroundStyle(.accent)
                .multilineTextAlignment(.trailing)
                .minimumScaleFactor(0.6)
                // A timer otherwise takes all the width it can get.
                .frame(maxWidth: context.isResting ? 170 : 110, alignment: .trailing)
        }
    }
}
