import SwiftUI

/// Beebo with a few words about what he's doing. Stays above the chat.
struct BeeboCard: View {
    let mood: BeeboMood
    /// Leaves more room for the chat while the keyboard is open.
    var isCompact = false

    var body: some View {
        HStack(spacing: Theme.Space.l) {
            BeeboView(mood: mood)
                .frame(height: height)
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(mood == .hello && !isCompact ? "Hi, I'm Beebo!" : "Beebo").heroTitleStyle()
                Text(words)
                    .foregroundStyle(.white.opacity(0.85))
                    .contentTransition(.opacity)
                    .lineLimit(isCompact ? 1 : nil)
            }
            .minimumScaleFactor(0.7)
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
        }
        // It takes up room above the chat, so it can't grow without end.
        .dynamicTypeSize(...(isCompact ? DynamicTypeSize.xLarge : .accessibility1))
        .heroCard(padding: isCompact ? Theme.Space.s : Theme.Space.l)
    }

    private var height: CGFloat {
        if isCompact { return 64 }
        return mood == .hello || mood == .asleep ? 128 : 96
    }

    private var words: LocalizedStringKey {
        switch mood {
        case .hello: "Your lifting buddy. What are we training?"
        case .listening: "I'm listening"
        case .thinking: "Hmm, let me think…"
        case .talking: "Here's what I think"
        case .proud: "Nice work!"
        case .asleep: "Taking a nap"
        }
    }
}
