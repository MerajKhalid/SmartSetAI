import Foundation

/// The user's settings that affect the coach's advice.
struct CoachSettings {
    var unit: WeightUnit
    var range = RepRange.standard
    var available = AvailableEquipment.everything

    /// Reads the same saved values that screens read with `@AppStorage`.
    static func saved(in defaults: UserDefaults = .standard) -> CoachSettings {
        CoachSettings(
            unit: defaults.string(forKey: WeightUnit.storageKey)
                .flatMap { WeightUnit(rawValue: $0) } ?? .regionDefault(),
            range: defaults.string(forKey: RepRange.storageKey)
                .flatMap { RepRange(rawValue: $0) } ?? .standard,
            available: defaults.string(forKey: AvailableEquipment.storageKey)
                .map { AvailableEquipment(rawValue: $0) } ?? .everything
        )
    }
}
