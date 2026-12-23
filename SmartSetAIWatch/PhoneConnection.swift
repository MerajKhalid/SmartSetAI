import Foundation
import WatchConnectivity

/// The link to the iPhone. A protocol for tests.
protocol PhoneConnection: AnyObject {
    var onSnapshot: ((Data) -> Void)? { get set }
    /// Called when the iPhone comes back within reach.
    var onReachable: (() -> Void)? { get set }
    /// Never lost: if the iPhone is out of range, it's delivered later.
    func send(setDone: Data)
}

final class ApplePhoneConnection: NSObject, PhoneConnection {
    var onSnapshot: ((Data) -> Void)?
    var onReachable: (() -> Void)?

    /// Call once the closures are set.
    func activate() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(setDone: Data) {
        let session = WCSession.default
        guard session.isReachable else { return queue(setDone) }
        // Arrives at once and opens the iPhone app in the background if needed.
        session.sendMessageData(setDone) { reply in
            Task { @MainActor in self.onSnapshot?(reply) }
        } errorHandler: { _ in
            Task { @MainActor in self.queue(setDone) }
        }
    }

    private func queue(_ setDone: Data) {
        WCSession.default.transferUserInfo([SyncKey.setDone: setDone])
    }
}

/// WatchConnectivity calls these on a background thread.
extension ApplePhoneConnection: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
        error: (any Error)?
    ) {
        // What arrived while the watch app was closed.
        receive(session.receivedApplicationContext)
    }

    nonisolated func session(
        _ session: WCSession, didReceiveApplicationContext context: [String: Any]
    ) {
        receive(context)
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        guard session.isReachable else { return }
        Task { @MainActor in onReachable?() }
    }

    private nonisolated func receive(_ context: [String: Any]) {
        guard let data = context[SyncKey.snapshot] as? Data else { return }
        Task { @MainActor in onSnapshot?(data) }
    }
}
