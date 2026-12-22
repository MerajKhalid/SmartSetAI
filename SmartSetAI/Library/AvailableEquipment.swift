import Foundation

/// The "equipment I have" setting. A string raw value lets `@AppStorage` save it.
struct AvailableEquipment: RawRepresentable, Equatable {
    static let storageKey = "missingEquipment"
    static let everything = AvailableEquipment(missing: [])

    /// Stores what's missing, rather than what's owned, so nothing is flagged by default.
    private var missing: Set<Equipment>

    init(missing: Set<Equipment>) {
        self.missing = missing.subtracting([.bodyOnly])
    }

    init(rawValue: String) {
        self.init(missing: Set(rawValue.split(separator: ",").compactMap {
            Equipment(rawValue: String($0))
        }))
    }

    var rawValue: String {
        missing.map(\.rawValue).sorted().joined(separator: ",")
    }

    /// Everything the user has, not counting body weight.
    var owned: Set<Equipment> {
        get { Set(Equipment.ownable).subtracting(missing) }
        set { self = AvailableEquipment(missing: Set(Equipment.ownable).subtracting(newValue)) }
    }

    /// Explains what's hidden when only showing exercises that can be done.
    var hidesText: String {
        let names = Equipment.ownable.filter(missing.contains).map(\.displayName)
        return switch names.count {
        case 0: "Everything is checked in My Equipment, so this hides nothing."
        case 1...3: "Hides exercises that need: \(names.joined(separator: ", "))"
        default: "Hides exercises that need any of the \(names.count) types you haven't checked."
        }
    }

    /// Setting body weight to false has no effect, because it's always available.
    subscript(equipment: Equipment) -> Bool {
        get { !missing.contains(equipment) }
        set {
            if newValue {
                missing.remove(equipment)
            } else if equipment != .bodyOnly {
                missing.insert(equipment)
            }
        }
    }
}
