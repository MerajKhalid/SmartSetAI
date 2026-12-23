import SwiftUI

extension View {
    /// Puts a list or form on the app's backdrop. Its rows need `.listRowBackground(.surface)`.
    func onBackdrop() -> some View {
        scrollContentBackground(.hidden).background(Backdrop())
    }
}
