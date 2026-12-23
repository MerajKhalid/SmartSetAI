import Foundation

enum PersonalRecord {
    /// - Parameter otherWeightsKg: Every other completed set of the exercise, ever.
    static func isRecord(
        weightKg: Double, exerciseName: String, otherWeightsKg: [Double]
    ) -> Bool {
        // The first set ever has nothing to beat.
        guard weightKg > 0, let best = otherWeightsKg.max() else { return false }
        // More weight on an assisted machine means more help.
        guard !exerciseName.localizedStandardContains("assisted") else { return false }
        // Allows for tiny differences from converting between pounds and kilograms.
        return weightKg - best >= 0.01
    }
}
