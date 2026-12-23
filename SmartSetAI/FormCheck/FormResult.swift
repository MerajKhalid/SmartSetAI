import Foundation

/// How one set went.
nonisolated struct FormResult: Equatable, Sendable {
    var reps = 0
    var shallowReps = 0
    /// Reps where the knees caved in.
    var cavedReps = 0

    /// From 0 to 100. Each rep loses half its points for each problem. Nil without any reps.
    var score: Int? {
        guard reps > 0 else { return nil }
        let problems = Double(shallowReps + cavedReps)
        return Int((100 - 50 * problems / Double(reps)).rounded())
    }
}
