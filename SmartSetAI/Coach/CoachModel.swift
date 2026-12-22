import Foundation

enum CoachAvailability: Equatable {
    case available
    case deviceNotSupported
    case turnedOff
    case downloading
    case languageNotSupported
}

/// The AI behind the coach. A protocol so tests can use a scripted one.
protocol CoachModel: AnyObject {
    var availability: CoachAvailability { get }
    /// Loads the model early, so that the first reply is quicker.
    func prepare()
    func respond(to message: String) async throws -> String
    /// Forgets the conversation.
    func startOver()
}

enum CoachError: LocalizedError {
    case declined
    case tooLong
    case busy
    case languageNotSupported
    case unavailable
    case other

    var errorDescription: String? {
        switch self {
        case .declined: "I can't help with that one. Try asking about your workouts."
        case .tooLong: "That was too much for me at once. Try a shorter question."
        case .busy: "I'm busy right now. Try again in a moment."
        case .languageNotSupported: "I don't speak that language yet."
        case .unavailable: "Apple Intelligence isn't ready right now. Try again later."
        case .other: "Something went wrong. Please try again."
        }
    }
}
