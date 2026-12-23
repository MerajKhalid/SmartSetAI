import SwiftUI

extension View {
    /// Turns a list row into the screen's main card.
    func heroRow() -> some View {
        padding(Theme.Space.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.colorScheme, .dark)
            .foregroundStyle(.white)
            .listRowInsets(EdgeInsets())
            .listRowBackground(HeroBackground())
            .listRowSeparator(.hidden)
    }
}
