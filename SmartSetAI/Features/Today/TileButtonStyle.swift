import SwiftUI

/// A small card with its icon above its title.
struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(TileLabelStyle())
            .padding(Theme.Space.l)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.surface, in: .rect(cornerRadius: Theme.cardRadius))
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect(cornerRadius: Theme.cardRadius))
    }
}

private struct TileLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            // Hidden text gives every symbol the same height, so the titles line up.
            Text(verbatim: "0").hidden()
                .overlay(alignment: .leading) { configuration.icon.fixedSize() }
                .font(.title2)
                .foregroundStyle(.accent)
            configuration.title
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.leading)
        }
    }
}
