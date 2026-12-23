import SwiftUI

/// A quieter action next to the main one.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? AnyShapeStyle(.accent) : AnyShapeStyle(.secondary))
            .padding(Theme.mainButtonHeight / 4)
            .frame(maxWidth: .infinity, minHeight: Theme.mainButtonHeight)
            .background(.accent.opacity(isEnabled ? 0.14 : 0.06), in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.capsule)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}
