import SwiftUI

/// A screen's main action: full width and filled with the accent color, or white on a hero card.
struct PrimaryButtonStyle: ButtonStyle {
    var isOnHero = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(SideBySideLabelStyle())
            .multilineTextAlignment(.center)
            .font(.headline)
            .foregroundStyle(isEnabled ? AnyShapeStyle(labelColor) : AnyShapeStyle(.secondary))
            .padding(Theme.mainButtonHeight / 4)
            .frame(maxWidth: .infinity, minHeight: Theme.mainButtonHeight)
            .background(
                isEnabled ? AnyShapeStyle(fill) : AnyShapeStyle(.quaternary), in: .capsule
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.capsule)
    }

    private var labelColor: Color { isOnHero ? .heroDeep : .onAccent }
    private var fill: Color { isOnHero ? .white : .accent }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
    static var primaryOnHero: PrimaryButtonStyle { PrimaryButtonStyle(isOnHero: true) }
}
