import Foundation

/// The rest timer's choices in Settings.
enum RestSettings {
    static let isOnKey = "restTimerIsOn"
    static let secondsKey = "restSeconds"
    static let standardSeconds = 90
    static let limits = 15...600
    /// How much one tap changes the time, in Settings and while resting.
    static let step = 15

    /// For example "1:30".
    static func text(seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
    }
}
