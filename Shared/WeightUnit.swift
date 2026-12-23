import Foundation

enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case lb, kg

    /// Key used to remember the user's choice in UserDefaults.
    static let storageKey = "weightUnit"
    private static let kgPerLb = 0.45359237

    var id: String { rawValue }

    static func regionDefault(for locale: Locale = .current) -> WeightUnit {
        locale.measurementSystem == .us ? .lb : .kg
    }

    func toKg(_ value: Double) -> Double {
        self == .kg ? value : value * Self.kgPerLb
    }

    func fromKg(_ kg: Double) -> Double {
        self == .kg ? kg : kg / Self.kgPerLb
    }

    /// For example "135 lb". Two decimals by default, so 1.25 kg plates display exactly.
    func format(kg: Double, maxDecimals: Int = 2, locale: Locale = .current) -> String {
        "\(number(kg: kg, maxDecimals: maxDecimals, locale: locale)) \(rawValue)"
    }

    /// The same without the unit, for when that's shown separately.
    func number(kg: Double, maxDecimals: Int = 2, locale: Locale = .current) -> String {
        fromKg(kg).formatted(.number.precision(.fractionLength(0...maxDecimals)).locale(locale))
    }

    /// Just the number, without "1,000" separators, for showing in a text field.
    func editableText(kg: Double, locale: Locale = .current) -> String {
        fromKg(kg).formatted(
            .number.precision(.fractionLength(0...2)).grouping(.never).locale(locale)
        )
    }
}
