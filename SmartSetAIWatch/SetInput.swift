import Foundation

/// The numbers being entered for a set, in the unit on screen.
struct SetInput {
    static let weightStep = 2.5
    static let maxWeight = 2000.0
    static let maxReps = 100

    var weight: Double
    var reps: Int
    private let unit: WeightUnit
    private let original: (weight: Double, kg: Double)

    init(_ set: WorkoutSnapshot.SetItem, unit: WeightUnit) {
        weight = unit.fromKg(set.weightKg)
        reps = set.reps
        self.unit = unit
        original = (weight, set.weightKg)
    }

    /// An unchanged weight is given back exactly, as converting it twice would alter it slightly.
    var weightKg: Double {
        weight == original.weight ? original.kg : unit.toKg(weight)
    }

}
