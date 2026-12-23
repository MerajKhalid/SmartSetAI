import Foundation

/// How fast the coach's replies appear.
struct ReplyPace: Equatable {
    /// The shortest time the coach thinks, as some replies are ready at once.
    let thinking: Duration
    /// The longest time typing one reply takes. Zero shows it whole.
    let longestTyping: Duration

    static let instant = ReplyPace(thinking: .zero, longestTyping: .zero)
    static let natural = ReplyPace(thinking: .milliseconds(1500), longestTyping: .seconds(5))
    /// For people who turned on Reduce Motion.
    static let withoutTyping = ReplyPace(thinking: .milliseconds(1500), longestTyping: .zero)

    /// Time between two steps, slow enough to see single letters appear.
    static let step = Duration.milliseconds(25)

    /// How many letters to add each step. More for long replies, so nobody has to wait long.
    func lettersPerStep(for count: Int) -> Int {
        let steps = max(Int(longestTyping / Self.step), 1)
        return max((count + steps - 1) / steps, 1)
    }
}
