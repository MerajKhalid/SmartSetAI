import Foundation

/// What a tap on the Home Screen widget or the Lock Screen opens in the app.
enum AppLink: Equatable {
    /// The Today screen, to choose a workout.
    case choose
    case continueWorkout
    case start(savedWorkout: String)

    var url: URL {
        var parts = URLComponents()
        parts.scheme = "smartsetai"
        switch self {
        case .choose: parts.host = "choose"
        case .continueWorkout: parts.host = "continue"
        case .start(let id):
            parts.host = "start"
            parts.queryItems = [URLQueryItem(name: "id", value: id)]
        }
        return parts.url!
    }

    init?(url: URL) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "smartsetai" else { return nil }
        switch parts.host {
        case "choose": self = .choose
        case "continue": self = .continueWorkout
        case "start":
            guard let id = parts.queryItems?.first(where: { $0.name == "id" })?.value else { return nil }
            self = .start(savedWorkout: id)
        default: return nil
        }
    }
}
