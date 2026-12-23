import Foundation
import Observation

/// The rest between two sets, shared by every screen. Remembers when the rest ends rather than
/// counting down, so it stays right even if the app is closed.
@Observable
final class RestTimer {
    static let endKey = "restEndsAt"

    /// Nil when not resting. The start only matters for drawing the countdown.
    private(set) var rest: ClosedRange<Date>?
    /// Goes up each time a rest runs out while the app is open, so the screen can vibrate.
    private(set) var finishedCount = 0

    @ObservationIgnored private let notifier: any RestNotifier
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var waiting: Task<Void, Never>?

    init(
        notifier: any RestNotifier, defaults: UserDefaults = .standard,
        now: @escaping () -> Date = { .now }
    ) {
        self.notifier = notifier
        self.defaults = defaults
        self.now = now
        if let end = defaults.object(forKey: Self.endKey) as? Date, end > now() {
            rest = now()...end
            waitForEnd()
        }
    }

    deinit { waiting?.cancel() }

    private var isOn: Bool { defaults.object(forKey: RestSettings.isOnKey) as? Bool ?? true }

    private var usualSeconds: Int {
        let saved = defaults.object(forKey: RestSettings.secondsKey) as? Int
        return saved ?? RestSettings.standardSeconds
    }

    func workoutChanged(_ change: SavedChange, hasActiveWorkout: Bool) {
        if !hasActiveWorkout {
            stop()
        } else if change.shouldRest {
            start()
        }
    }

    /// The returned task finishes when the notification has been arranged.
    @discardableResult
    func start() -> Task<Void, Never>? {
        guard isOn else { return nil }
        let start = now()
        set(start...start.addingTimeInterval(TimeInterval(usualSeconds)))
        return Task {
            guard await notifier.requestAccess(), let end = rest?.upperBound else { return }
            // Read again, because the user may have changed or skipped the rest by now.
            notifier.schedule(at: end)
        }
    }

    /// - Parameter seconds: Negative to shorten the rest, which ends it if there's no time left.
    func add(seconds: Int) {
        guard let rest else { return }
        let end = rest.upperBound.addingTimeInterval(TimeInterval(seconds))
        guard end > now() else { return stop() }
        set(min(rest.lowerBound, end)...end)
        notifier.schedule(at: end)
    }

    func stop() {
        guard rest != nil else { return }
        set(nil)
        notifier.cancel()
    }

    /// Ends the rest if its time is up. The app is paused in the background, so this can run late.
    func finishIfOver() {
        guard let end = rest?.upperBound, end <= now() else { return }
        set(nil)
        // Much later, the notification has already told the user.
        if now().timeIntervalSince(end) < 2 { finishedCount += 1 }
    }

    private func set(_ new: ClosedRange<Date>?) {
        rest = new
        defaults.set(new?.upperBound, forKey: Self.endKey)
        waitForEnd()
    }

    private func waitForEnd() {
        waiting?.cancel()
        guard let end = rest?.upperBound else { return }
        let seconds = end.timeIntervalSince(now())
        waiting = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.finishIfOver()
        }
    }
}
