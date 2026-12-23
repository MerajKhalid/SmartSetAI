import SwiftUI

/// Switches between pounds and kilograms with one tap.
struct WeightUnitButton: View {
    @Binding var unit: WeightUnit

    var body: some View {
        Button(unit.rawValue) { unit = unit == .lb ? .kg : .lb }
            .fontWeight(.semibold)
            .contentTransition(.opacity)
            .animation(.snappy, value: unit)
            .accessibilityLabel("Weight unit")
            .accessibilityValue(unit == .lb ? "Pounds" : "Kilograms")
            .accessibilityHint("Switches between pounds and kilograms")
    }
}
