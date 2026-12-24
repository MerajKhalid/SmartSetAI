import Foundation

/// How much of the rest timer is shown. The user slides it down to make it small.
enum RestBarSize: String {
    case large, small

    static let storageKey = "restBarSize"
    /// How far to slide, in points, before it changes.
    static let distance = 40.0

    /// - Parameter drag: Where the finger was heading when it let go. Positive is down.
    func after(drag: Double) -> RestBarSize {
        if drag > Self.distance { return .small }
        return drag < -Self.distance ? .large : self
    }
}
