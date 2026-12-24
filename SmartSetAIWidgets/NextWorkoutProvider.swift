import WidgetKit

/// Has a single entry, because the app refreshes the widget whenever something changes.
struct NextWorkoutProvider: TimelineProvider {
    private static let example = WidgetContent(saved: [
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
