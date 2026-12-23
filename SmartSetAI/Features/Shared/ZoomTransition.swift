import SwiftData
import SwiftUI

extension View {
    /// Lets the screen a card opens grow out of it.
    func zoomSource(id: PersistentIdentifier, in namespace: Namespace.ID) -> some View {
        matchedTransitionSource(id: id, in: namespace) {
            $0.clipShape(.rect(cornerRadius: Theme.cardRadius))
        }
    }

    /// Makes a pushed screen grow out of the card with the same ID.
    @ViewBuilder
    func zoomTransition(from id: PersistentIdentifier, in namespace: Namespace.ID?) -> some View {
        if let namespace {
            navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            self
        }
    }
}
