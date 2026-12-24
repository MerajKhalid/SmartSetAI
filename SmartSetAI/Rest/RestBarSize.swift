import Foundation

/// How much of the rest timer is shown. Small until the user makes it large.
enum RestBarSize {
    case large, small

    /// How far to slide, in points, before it changes.
    static let distance = 40.0

    /// - Parameter drag: Where the finger was heading when it let go. Positive is down.
    func after(drag: Double) -> RestBarSize {
        if drag > Self.distance { return .small }
        return drag < -Self.distance ? .large : self
    }
}
