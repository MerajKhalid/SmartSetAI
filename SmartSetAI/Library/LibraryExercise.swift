import Foundation

/// One exercise from the bundled free-exercise-db file. Separate from `Exercise`, which is
/// the user's own data; the two are matched by name.
struct LibraryExercise: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let level: String
    /// "push", "pull" or "static".
    let force: String?
    /// "compound" or "isolation".
    let mechanic: String?
    let equipment: Equipment
    let primaryMuscles: [Muscle]
    let secondaryMuscles: [Muscle]
    let instructions: [String]

    /// Every muscle worked, main ones first. For example "Chest, also shoulders and triceps".
    var musclesText: String {
        let main = primaryMuscles.map(\.displayName).formatted(.list(type: .and))
        guard !secondaryMuscles.isEmpty else { return main }
        let others = secondaryMuscles.map { $0.displayName.lowercased() }
        return "\(main), also \(others.formatted(.list(type: .and)))"
    }
}

/// Raw values are the names used in the data file.
enum Equipment: String, Decodable, CaseIterable, Identifiable {
    case bodyOnly = "body only"
    case barbell
    case dumbbell
    case kettlebells
    case cable
    case machine
    case curlBar = "e-z curl bar"
    case bands
    case medicineBall = "medicine ball"
    case exerciseBall = "exercise ball"
    case foamRoll = "foam roll"
    case other

    /// Everything except body weight, which everyone has.
    static let ownable = allCases.filter { $0 != .bodyOnly }

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bodyOnly: "Body weight"
        case .barbell: "Barbell"
        case .dumbbell: "Dumbbells"
        case .kettlebells: "Kettlebells"
        case .cable: "Cable machine"
        case .machine: "Weight machines"
        case .curlBar: "EZ curl bar"
        case .bands: "Resistance bands"
        case .medicineBall: "Medicine ball"
        case .exerciseBall: "Exercise ball"
        case .foamRoll: "Foam roller"
        case .other: "Other equipment"
        }
    }

    /// For example "Needs barbell".
    var needsText: String {
        self == .curlBar ? "Needs EZ curl bar" : "Needs \(displayName.lowercased())"
    }
}

/// Raw values are the names used in the data file.
enum Muscle: String, Decodable, CaseIterable, Identifiable {
    case abdominals, abductors, adductors, biceps, calves, chest, forearms, glutes, hamstrings
    case lats
    case lowerBack = "lower back"
    case middleBack = "middle back"
    case neck, quadriceps, shoulders, traps, triceps

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .abductors: "Abductors (outer hip)"
        case .adductors: "Adductors (inner thigh)"
        default: rawValue.prefix(1).uppercased() + rawValue.dropFirst()
        }
    }
}
