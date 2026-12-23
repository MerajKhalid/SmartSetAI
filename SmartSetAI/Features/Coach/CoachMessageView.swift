import SwiftUI

struct CoachMessageView: View {
    let message: CoachMessage
    let viewModel: CoachViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text(typedText)
                .foregroundStyle(isUser ? Color.white : Color.primary)
                .padding(Theme.Space.l)
                .background(isUser ? Color.heroFill : Color.surface, in: .rect(cornerRadius: Theme.cardRadius))
                .accessibilityLabel("\(isUser ? "You" : "Beebo"): \(message.text)")
                .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
                // A gap on the other side shows who is talking without relying on color.
                .padding(isUser ? .leading : .trailing, Theme.Space.xl * 2)
            // A card comes after the words that explain it.
            if message.typedCount == nil {
                ForEach(message.cards) { card in
                    CoachCardView(card: card, viewModel: viewModel)
                }
            }
        }
    }

    /// Ends with the rest of the current word, invisible, so a word being typed doesn't
    /// jump to the next line halfway.
    private var typedText: AttributedString {
        guard let count = message.typedCount else { return AttributedString(message.text) }
        let rest = message.text.dropFirst(count)
        var hidden = AttributedString(String(rest.prefix { !$0.isWhitespace }))
        hidden.foregroundColor = .clear
        return AttributedString(String(message.text.prefix(count))) + hidden
    }

    private var isUser: Bool { message.sender == .user }
}
