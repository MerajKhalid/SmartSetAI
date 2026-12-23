import SwiftUI
import WidgetKit

struct NextWorkoutEntry: TimelineEntry {
    let date: Date
    let content: WidgetContent
}

/// Has a single entry, because the app refreshes the widget whenever something changes.
struct NextWorkoutProvider: TimelineProvider {
    private static let example = WidgetContent(activeName: nil, saved: [
        .init(id: "1", name: "Push Day"), .init(id: "2", name: "Pull Day"),
        .init(id: "3", name: "Leg Day"),
    ])

    func placeholder(in context: Context) -> NextWorkoutEntry {
        NextWorkoutEntry(date: .now, content: Self.example)
    }

    func getSnapshot(in context: Context, completion: @escaping (NextWorkoutEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : current())
    }

    func getTimeline(
        in context: Context, completion: @escaping (Timeline<NextWorkoutEntry>) -> Void
    ) {
        completion(Timeline(entries: [current()], policy: .never))
    }

    private func current() -> NextWorkoutEntry {
        NextWorkoutEntry(date: .now, content: .load(from: WidgetContent.sharedURL) ?? .empty)
    }
}

struct NextWorkoutWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextWorkout", provider: NextWorkoutProvider()) { entry in
            NextWorkoutView(content: entry.content)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Next Workout")
        .description("Start one of your saved workouts.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct NextWorkoutView: View {
    let content: WidgetContent
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let name = content.activeName {
            message("Continue workout", detail: name, symbol: "timer")
                .widgetURL(AppLink.continueWorkout.url)
        } else if content.saved.isEmpty {
            message("Create a workout", detail: "Then start it from here.", symbol: "plus")
                .widgetURL(AppLink.choose.url)
        } else if family == .systemSmall {
            // A small widget is a single button, so the choice is made in the app.
            message("Start next workout", detail: "Tap to choose", symbol: "dumbbell.fill")
                .widgetURL(AppLink.choose.url)
        } else {
            choices.widgetURL(AppLink.choose.url)
        }
    }

    private func message(_ title: String, detail: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol).font(.title2).foregroundStyle(.accent)
            Spacer()
            Text(title).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Start next workout", systemImage: "dumbbell.fill").font(.headline)
            LazyVGrid(columns: [GridItem(), GridItem()], spacing: 8) {
                ForEach(content.saved.prefix(WidgetContent.maxSaved)) { workout in
                    Link(destination: AppLink.start(savedWorkout: workout.id).url) {
                        Text(workout.name)
                            .font(.subheadline.bold())
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .padding(.horizontal, 8)
                            .background(.accent.opacity(0.2), in: .rect(cornerRadius: Theme.radius))
                    }
                    .accessibilityLabel("Start \(workout.name)")
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

#Preview(as: .systemMedium) {
    NextWorkoutWidget()
} timeline: {
    NextWorkoutEntry(date: .now, content: WidgetContent(activeName: nil, saved: [
        .init(id: "1", name: "Push Day"), .init(id: "2", name: "Pull Day"),
    ]))
    NextWorkoutEntry(date: .now, content: WidgetContent(activeName: "Push Day", saved: []))
    NextWorkoutEntry(date: .now, content: .empty)
}
