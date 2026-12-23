import Foundation

/// Passes changes on to everything outside the app's own screens.
final class WorkoutPublisher {
    private let repository: any WorkoutRepository
    private let rest: RestTimer
    private let activity: WorkoutActivityController?
    private let widget: WidgetUpdater
    private let watch: WatchSync?

    /// - Parameters:
    ///   - activity: Nil to leave the Lock Screen alone.
    ///   - watch: Nil to leave the watch alone.
    init(
        repository: any WorkoutRepository, rest: RestTimer,
        activity: WorkoutActivityController?, widget: WidgetUpdater,
        watch: WatchSync? = nil
    ) {
        self.repository = repository
        self.rest = rest
        self.activity = activity
        self.widget = widget
        self.watch = watch
    }

    func workoutChanged(_ change: SavedChange) {
        // On an error, a rest is left alone rather than stopped.
        if let active = try? repository.workouts().contains(where: \.isActive) {
            rest.workoutChanged(change, hasActiveWorkout: active, doneAt: watch?.doneAt)
        }
        publish()
    }

    /// The returned task finishes when the Lock Screen has changed.
    @discardableResult
    func publish() -> Task<Void, Never>? {
        // The app itself is unaffected by an error here, and the next change tries again.
        try? widget.update(from: repository)
        watch?.send()
        guard let active = try? repository.activeWorkout() else {
            return activity?.show(nil, rest: nil)
        }
        return activity?.show(
            WorkoutActivityAttributes(name: active.name, startedAt: active.date), rest: rest.rest
        )
    }

    /// A button on the Lock Screen.
    func handle(_ action: RestAction) async {
        switch action {
        case .add(let seconds): rest.add(seconds: seconds)
        case .skip: rest.stop()
        }
        // Waits, because iOS may pause the app as soon as this returns.
        await publish()?.value
    }
}
