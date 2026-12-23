import SwiftUI

extension View {
    /// For a main screen that shows its own `ScreenHeader`. The bar keeps the title for the
    /// back button of the next screen, but doesn't show it.
    func hidesBarTitle(_ title: LocalizedStringKey) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Color.clear.accessibilityHidden(true) }
            }
    }

    /// Puts a list or form on the app's backdrop. Its rows need `.listRowBackground(.surface)`.
    func onBackdrop() -> some View {
        scrollContentBackground(.hidden).background(Backdrop())
    }
}
