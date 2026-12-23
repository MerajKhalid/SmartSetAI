import SwiftUI

/// A small card with its symbol above its title.
struct TileLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .title3) private var size = 48.0

    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: Theme.Space.m) {
            configuration.icon
                .font(.title3.weight(.semibold))
                .foregroundStyle(.onAccent)
                .frame(width: size, height: size)
                .background(.accent, in: .circle)
            configuration.title
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, Theme.Space.l)
        .padding(.horizontal, Theme.Space.s)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.surface, in: .rect(cornerRadius: Theme.cardRadius))
    }
}
