import Foundation
import WatchConnectivity

/// The link to the watch. A protocol for tests.
protocol WatchConnection: AnyObject {
    /// Called with a set from the watch. Returns the newest snapshot, to send as the answer.
    var onReceive: ((Data) -> Data?)? { get set }
    /// Called when the watch app can be reached for the first time, or was just installed.
    var onReady: (() -> Void)? { get set }
    /// Only the newest matters, so it replaces any that the watch hasn't received yet.
    func send(snapshot: Data)
}

/// Talks to the watch directly over Bluetooth or Wi-Fi, using Apple's WatchConnectivity.
final class AppleWatchConnection: NSObject, WatchConnection {
    var onReceive: ((Data) -> Data?)?
    var onReady: (() -> Void)?

    /// Call once the two closures are set, as sets may already be waiting.
    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(snapshot: Data) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isWatchAppInstalled else { return }
        // On an error, the next change tries again.
        try? session.updateApplicationContext([SyncKey.snapshot: snapshot])
    }
}

/// WatchConnectivity calls these on a background thread.
extension AppleWatchConnection: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
        error: (any Error)?
    ) {
        Task { @MainActor in onReady?() }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in onReady?() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The user switched to another watch.
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func session(
        _ session: WCSession, didReceiveMessageData messageData: Data,
        replyHandler: @escaping (Data) -> Void
    ) {
        nonisolated(unsafe) let reply = replyHandler
        Task { @MainActor in reply(onReceive?(messageData) ?? Data()) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let data = userInfo[SyncKey.setDone] as? Data else { return }
        Task { @MainActor in _ = onReceive?(data) }
    }
}
