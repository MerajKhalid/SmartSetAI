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

    // MARK: - Digital Crown

    /// These numbers after turning the crown. Counted in steps from the planned ones, so a weight
    /// that isn't on a whole step isn't rounded by accident.
    func turned(weightSteps: Double, repSteps: Double) -> SetInput {
        var new = self
        if weightSteps.rounded() != 0 {
            let changed = weight + weightSteps.rounded() * Self.weightStep
            new.weight = min(max(changed, 0), Self.maxWeight)
        }
        new.reps = min(max(reps + Int(repSteps.rounded()), 0), Self.maxReps)
        return new
    }

    var weightStepLimits: ClosedRange<Double> {
        // Rounded up, so that it can always go all the way down to 0.
        let down = (weight / Self.weightStep).rounded(.up)
        let up = ((Self.maxWeight - weight) / Self.weightStep).rounded(.up)
        return -down...max(up, 0)
    }

    var repStepLimits: ClosedRange<Double> {
        Double(-reps)...Double(max(Self.maxReps - reps, 0))
    }
}
