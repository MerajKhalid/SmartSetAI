import SwiftUI

/// A quieter action next to the main one.
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(SideBySideLabelStyle())
            .multilineTextAlignment(.center)
            .font(.headline)
            .foregroundStyle(isEnabled ? AnyShapeStyle(.accent) : AnyShapeStyle(.secondary))
            .padding(Theme.mainButtonHeight / 4)
            .frame(maxWidth: .infinity, minHeight: Theme.mainButtonHeight)
            // Any stronger, and the text would be too faint on it in light mode.
            .background(.accent.opacity(isEnabled ? 0.09 : 0.06), in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.capsule)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}
