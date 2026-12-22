import Foundation

/// How an exercise's weight goes up and down.
enum LoadKind {
    /// Barbells, machines and cables, which can be loaded to almost any weight.
    case standard
    /// Only comes in whole steps, so 12 lb goes to 15 lb rather than 17 lb.
    case dumbbell
    /// Big lifts such as squats and leg presses, where strong legs need bigger jumps.
    case heavyLegs

    /// - Parameter equipment: Nil for an exercise the user made up, where only the name can tell.
    init(name: String, equipment: Equipment?) {
        func nameHas(_ words: [String]) -> Bool {
            words.contains { name.localizedCaseInsensitiveContains($0) }
        }
        if equipment == .dumbbell || (equipment == nil && nameHas(["dumbbell"])) {
            self = .dumbbell
        } else if [nil, .barbell, .machine, .other].contains(equipment),
                  nameHas(["squat", "leg press", "deadlift", "hip thrust", "glute bridge"]),
                  // Balance, grip or shoulders limit these, or they train smaller muscles.
                  !nameHas(["calf", "overhead", "jerk", "jump", "pistol", "sissy", "one-arm"]) {
            self = .heavyLegs
        } else if equipment == nil, !nameHas(["squat", "machine", "barbell", "cable"]) {
            // "Shoulder Press" might be done with dumbbells, so it's safest to assume so.
            self = .dumbbell
        } else {
            self = .standard
        }
    }

    func step(in unit: WeightUnit) -> Double {
        let step = unit == .lb ? 5 : 2.5
        return self == .heavyLegs ? step * 2 : step
    }

    /// How much of the weight to add or take off for each rep outside the range.
    var changePerRep: Double { self == .heavyLegs ? 0.04 : 0.03 }

    /// The most to change at once, because very high reps say little about a much heavier weight.
    var largestChange: Double { self == .heavyLegs ? 0.30 : 0.25 }
}
