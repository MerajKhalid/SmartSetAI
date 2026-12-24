import Foundation
import SwiftData
import WidgetKit

/// Tells the Home Screen widget which workouts there are.
final class WidgetUpdater {
    private let url: URL?
    private let reload: () -> Void
    private var last: WidgetContent?

    /// - Parameter url: The file the widget reads. Nil turns updates off.
    init(url: URL?, reload: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }) {
        self.url = url
        self.reload = reload
        last = WidgetContent.load(from: url)
    }

    /// Does nothing when nothing changed, because iOS limits how often a widget can refresh.
    func update(from repository: any WorkoutRepository) throws {
        guard let url else { return }
        let content = try Self.content(from: repository)
        guard content != last else { return }
        try content.save(to: url)
        last = content
        reload()
    }

    /// The workouts not done for the longest come first, as they're the likeliest to be next.
    static func content(from repository: any WorkoutRepository) throws -> WidgetContent {
        let saved = try repository.savedWorkouts().map { workout in
            (workout: workout, last: workout.sessions.map(\.date).max() ?? .distantPast)
        }
        // Workouts never done stay A to Z. A plain sort doesn't promise to keep that order.
        let next = saved.enumerated()
            .sorted { ($0.element.last, $0.offset) < ($1.element.last, $1.offset) }
            .map(\.element.workout)
        let active = try repository.activeWorkout()
        return WidgetContent(
            activeName: active?.name, activeSince: active?.date,
            saved: next.compactMap { workout in
                workout.persistentModelID.token.map { .init(id: $0, name: workout.name) }
            }.prefix(WidgetContent.maxSaved).map { $0 }
        )
    }
}
