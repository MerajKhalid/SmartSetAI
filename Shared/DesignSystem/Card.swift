import SwiftUI

extension View {
    /// A quiet card, for everything except the main one.
    func card() -> some View {
        padding(Theme.Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.surface, in: .rect(cornerRadius: Theme.cardRadius))
    }

    /// The screen's main card.
    func heroCard(padding: CGFloat = Theme.Space.xl) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background(HeroBackground())
            .clipShape(.rect(cornerRadius: Theme.cardRadius))
            .environment(\.colorScheme, .dark)
    }
}
