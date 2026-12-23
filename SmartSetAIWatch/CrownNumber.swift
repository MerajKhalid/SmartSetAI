import SwiftUI

/// A large number that the Digital Crown changes once it's tapped.
struct CrownNumber: View {
    let title: LocalizedStringKey
    let text: String
    let unit: String
    /// How many steps up or down from where it started.
    @Binding var steps: Double
    let limits: ClosedRange<Double>
    let isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.figure)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text(unit).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.horizontal, Theme.Space.xs)
        .frame(maxWidth: .infinity, minHeight: 60)
        .background(.surface, in: .rect(cornerRadius: Theme.radius + Theme.Space.s))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius + Theme.Space.s)
                .strokeBorder(.accent, lineWidth: 2)
                .opacity(isFocused ? 1 : 0)
        }
        .focusable()
        .digitalCrownRotation(
            $steps, from: limits.lowerBound, through: limits.upperBound, by: 1,
            sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(text) \(unit)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: steps = min(steps + 1, limits.upperBound)
            case .decrement: steps = max(steps - 1, limits.lowerBound)
            @unknown default: break
            }
        }
    }
}
