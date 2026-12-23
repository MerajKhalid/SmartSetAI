#if os(iOS)
import ActivityKit
import AppIntents
import Foundation

/// The workout on the Lock Screen and in the Dynamic Island.
struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Nil when not resting.
        var rest: ClosedRange<Date>?
    }

    let name: String
    let startedAt: Date
}

enum RestAction: Equatable {
    case add(seconds: Int)
    case skip
}

/// Connects the Lock Screen buttons to the app. iOS runs them inside the app, which sets the
/// handler when it opens. The widget only needs to know that the buttons exist.
@MainActor
enum RestControls {
    static var handle: ((RestAction) async -> Void)?
}

struct LengthenRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Lengthen Rest"
    static let isDiscoverable = false
    static let seconds = 15

    func perform() async throws -> some IntentResult {
        await RestControls.handle?(.add(seconds: Self.seconds))
        return .result()
    }
}

struct SkipRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Skip Rest"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        await RestControls.handle?(.skip)
        return .result()
    }
}
#endif
