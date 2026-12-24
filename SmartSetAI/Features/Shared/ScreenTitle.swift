import SwiftUI

/// The name of a main screen, with its symbol. Sits in the bar, next to the buttons.
struct ScreenTitle: View {
    let title: LocalizedStringKey
    let symbol: Image

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            symbol
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.onAccent)
                .frame(width: 36, height: 36)
                .background(.accent, in: .circle)
                .accessibilityHidden(true)
            Text(title)
                .heroTitleStyle()
                .foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
        }
        // The bar has a fixed height.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .fixedSize()
        // Holding it shows a large version instead, like the system's own bar items.
        .accessibilityShowsLargeContentViewer {
            Label { Text(title) } icon: { symbol }
        }
    }
}

extension View {
    /// Titles a main screen. The next screen's back button uses the same name.
    func screenTitle(_ title: LocalizedStringKey, symbol: Image) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { ScreenTitle(title: title, symbol: symbol) }
                    // Not a button, so no glass behind it.
                    .sharedBackgroundVisibility(.hidden)
                // Hides the bar's own small title.
                ToolbarItem(placement: .principal) { Color.clear.accessibilityHidden(true) }
            }
    }
}
