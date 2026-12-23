import Foundation

nonisolated enum FormText {
    /// For example "Form 88 · 2 shallow · 1 knees in".
    static func summary(score: Int, shallowReps: Int, cavedReps: Int) -> String {
        var parts = ["Form \(score)"]
        if shallowReps > 0 { parts.append("\(shallowReps) shallow") }
        if cavedReps > 0 { parts.append("\(cavedReps) knees in") }
        return parts.joined(separator: " · ")
    }

    /// One line of advice for each problem. Empty when there were none.
    static func advice(for result: FormResult) -> [String] {
        var lines: [String] = []
        if result.shallowReps > 0 {
            lines.append("\(reps(result.shallowReps)) too shallow. Try to get your thighs level.")
        }
        if result.cavedReps > 0 {
            lines.append(
                "Knees moved in on \(reps(result.cavedReps)). Try to keep them over your toes."
            )
        }
        return lines
    }

    static func reps(_ count: Int) -> String { count == 1 ? "1 rep" : "\(count) reps" }

    /// The short hint shown while filming.
    static func hint(for counter: SquatCounter, isInView: Bool) -> String {
        guard isInView else { return "Get your whole body in view" }
        if counter.phase == .gettingReady { return "Stand still for a moment" }
        guard let last = counter.lastRep else { return "Ready, start your set" }
        if last.isShallow { return "Go deeper" }
        return last.isCaved ? "Keep your knees out" : "Good rep"
    }
}
