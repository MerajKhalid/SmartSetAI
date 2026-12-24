import SwiftUI
import WidgetKit

struct NextWorkoutView: View {
    let content: WidgetContent
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let name = content.activeName {
            WidgetMessage(
                title: name, detail: "In progress", since: content.activeSince, action: "Continue"
            )
            .widgetURL(AppLink.continueWorkout.url)
        } else if content.saved.isEmpty {
            WidgetMessage(
                title: "Create a workout", detail: "Then start it from here.", action: "Create"
            )
            .widgetURL(AppLink.choose.url)
        } else if family == .systemSmall {
            // A small widget is a single button, so the choice is made in the app.
            WidgetMessage(title: "Next workout", detail: "Tap to choose", action: "Choose")
                .widgetURL(AppLink.choose.url)
        } else {
            WorkoutChoices(saved: content.saved).widgetURL(AppLink.choose.url)
        }
    }
}
