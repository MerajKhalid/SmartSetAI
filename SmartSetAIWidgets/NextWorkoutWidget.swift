import SwiftUI
import WidgetKit

struct NextWorkoutWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextWorkout", provider: NextWorkoutProvider()) { entry in
            NextWorkoutView(content: entry.content)
                .foregroundStyle(.white)
                .environment(\.colorScheme, .dark)
                .containerBackground(for: .widget) { HeroBackground() }
        }
        .configurationDisplayName("Next Workout")
        .description("Start one of your saved workouts.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemMedium) {
    NextWorkoutWidget()
} timeline: {
    NextWorkoutEntry(date: .now, content: WidgetContent(saved: [
        .init(id: "1", name: "Push Day"), .init(id: "2", name: "Pull Day"),
    ]))
    NextWorkoutEntry(date: .now, content: WidgetContent(activeName: "Push Day", activeSince: .now))
    NextWorkoutEntry(date: .now, content: .empty)
}
