import SwiftData
import SwiftUI

extension View {
    /// Fades and shrinks a card as it scrolls off, and lets the screen it opens grow out of it.
    func cardMotion(id: PersistentIdentifier, in namespace: Namespace.ID) -> some View {
        modifier(CardMotion(id: id, namespace: namespace))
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

private struct CardMotion: ViewModifier {
    let id: PersistentIdentifier
    let namespace: Namespace.ID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .matchedTransitionSource(id: id, in: namespace) {
                $0.clipShape(.rect(cornerRadius: Theme.cardRadius))
            }
            .scrollTransition { [reduceMotion] card, phase in
                card
                    .opacity(phase.isIdentity ? 1 : 0.4)
                    .scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.94)
            }
    }
}
