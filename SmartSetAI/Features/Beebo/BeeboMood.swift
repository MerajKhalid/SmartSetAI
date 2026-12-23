import Foundation

/// What Beebo is doing. It decides how he stands and looks.
enum BeeboMood: Equatable, CaseIterable {
    /// Before the first message.
    case hello
    case listening, thinking, talking
    /// Something was logged or saved.
    case proud
    /// The AI isn't available.
    case asleep
}
