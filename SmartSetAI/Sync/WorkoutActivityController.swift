import ActivityKit
import Foundation

/// What the Lock Screen shows. A protocol for tests, which have no Lock Screen.
protocol ActivityPresenter {
    /// When the workout on the Lock Screen started, or nil if there's none.
    var shownWorkout: Date? { get }
    /// Throws when the app isn't open, or the user turned Live Activities off.
    func start(_ attributes: WorkoutActivityAttributes, rest: ClosedRange<Date>?) throws
    func update(rest: ClosedRange<Date>?) async
    func end() async
}

struct LockScreenPresenter: ActivityPresenter {
    private typealias WorkoutActivity = Activity<WorkoutActivityAttributes>

    var shownWorkout: Date? {
        WorkoutActivity.activities.first {
            $0.activityState == .active || $0.activityState == .stale
        }?.attributes.startedAt
    }

    func start(_ attributes: WorkoutActivityAttributes, rest: ClosedRange<Date>?) throws {
        _ = try WorkoutActivity.request(attributes: attributes, content: content(rest))
    }

    func update(rest: ClosedRange<Date>?) async {
        for activity in WorkoutActivity.activities { await activity.update(content(rest)) }
    }

    func end() async {
        for activity in WorkoutActivity.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func content(
        _ rest: ClosedRange<Date>?
    ) -> ActivityContent<WorkoutActivityAttributes.ContentState> {
        ActivityContent(state: .init(rest: rest), staleDate: rest?.upperBound)
    }
}

/// Keeps the Lock Screen up to date. It's shown for the whole workout rather than per rest,
/// because iOS only lets an app start one while it's open, but update it at any time.
final class WorkoutActivityController {
    static let startedKey = "lockScreenWorkout"

    private let presenter: any ActivityPresenter
    private let defaults: UserDefaults
    private var last: Task<Void, Never>?

    init(presenter: any ActivityPresenter, defaults: UserDefaults = .standard) {
        self.presenter = presenter
        self.defaults = defaults
    }

    /// The returned task finishes when the Lock Screen has changed. Changes wait for each other,
    /// so an older one can't replace a newer one.
    @discardableResult
    func show(_ workout: WorkoutActivityAttributes?, rest: ClosedRange<Date>?) -> Task<Void, Never> {
        let previous = last
        let task = Task {
            await previous?.value
            await apply(workout, rest: rest)
        }
        last = task
        return task
    }

    private func apply(_ workout: WorkoutActivityAttributes?, rest: ClosedRange<Date>?) async {
        let shown = presenter.shownWorkout
        guard let workout else {
            if shown != nil { await presenter.end() }
            return
        }
        if shown == workout.startedAt { return await presenter.update(rest: rest) }
        if shown != nil { await presenter.end() }
        // Swiping it away means the user doesn't want it for this workout.
        guard defaults.object(forKey: Self.startedKey) as? Date != workout.startedAt else { return }
        do {
            try presenter.start(workout, rest: rest)
            defaults.set(workout.startedAt, forKey: Self.startedKey)
        } catch {
            // Tried again at the next change. The rest timer works without it.
        }
    }
}
