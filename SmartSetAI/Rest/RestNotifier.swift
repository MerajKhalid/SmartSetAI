import Foundation
import UserNotifications

/// Tells the user that a rest is over while the app isn't open. A protocol for tests.
protocol RestNotifier {
    /// Asks the user the first time only. Returns false if they said no.
    func requestAccess() async -> Bool
    /// Replaces any earlier notification.
    func schedule(at date: Date)
    func cancel()
}

/// Made by the iPhone itself, so nothing is sent over the internet. iOS doesn't show it while
/// the app is open, where a vibration is used instead.
struct LocalRestNotifier: RestNotifier {
    private static let id = "restOver"
    private let center = UNUserNotificationCenter.current()

    func requestAccess() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func schedule(at date: Date) {
        let seconds = date.timeIntervalSinceNow
        guard seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Rest is over"
        content.body = "Time for your next set."
        content.sound = .default
        center.add(UNNotificationRequest(
            identifier: Self.id, content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        ))
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.id])
        center.removeDeliveredNotifications(withIdentifiers: [Self.id])
    }
}

/// For UI tests, where a permission question would cover the screen.
struct SilentRestNotifier: RestNotifier {
    func requestAccess() async -> Bool { false }
    func schedule(at date: Date) {}
    func cancel() {}
}
