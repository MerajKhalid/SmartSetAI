import SwiftUI

struct CoachMessageView: View {
    let message: CoachMessage
    let viewModel: CoachViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text(message.text)
                .foregroundStyle(isUser ? Color.white : Color.primary)
                .padding(Theme.Space.l)
                .background(isUser ? Color.heroFill : Color.surface, in: .rect(cornerRadius: Theme.cardRadius))
                .accessibilityLabel("\(isUser ? "You" : "Coach"): \(message.text)")
                .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
                // A gap on the other side shows who is talking without relying on color.
                .padding(isUser ? .leading : .trailing, Theme.Space.xl * 2)
            ForEach(message.cards) { card in
                CoachCardView(card: card, viewModel: viewModel)
            }
        }
    }

    private var isUser: Bool { message.sender == .user }
}
