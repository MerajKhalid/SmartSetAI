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

    /// Called when a rest starts, changes or ends.
    @ObservationIgnored var onChange: (() -> Void)?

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

    /// - Parameter doneAt: When the set was done, if that wasn't just now.
    func workoutChanged(_ change: SavedChange, hasActiveWorkout: Bool, doneAt: Date? = nil) {
        if !hasActiveWorkout {
            stop()
        } else if change.shouldRest {
            start(at: doneAt)
        }
    }

    /// The returned task finishes when the notification has been arranged.
    @discardableResult
    func start(at date: Date? = nil) -> Task<Void, Never>? {
        guard isOn else { return nil }
        // The watch's clock can be slightly ahead.
        let start = min(date ?? now(), now())
        let end = start.addingTimeInterval(TimeInterval(usualSeconds))
        if date != nil {
            // An older set arriving late mustn't cut short the rest after a newer one.
            guard end > now(), end > rest?.upperBound ?? .distantPast else { return nil }
        }
        set(start...end)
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
        onChange?()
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
