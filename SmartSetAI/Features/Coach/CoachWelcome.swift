import SwiftUI

/// Shown before the first message.
struct CoachWelcome: View {
    let onAsk: (String) -> Void

    private struct Starter: Identifiable {
        let question: String
        let systemImage: String
        var id: String { question }
    }

    private static let starters = [
        Starter(question: "What did I do in my last workout?", systemImage: "calendar"),
        Starter(question: "What weight should I use for squats?", systemImage: "scalemass.fill"),
        Starter(question: "Make me a dumbbell leg workout", systemImage: "dumbbell.fill"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            SectionHeader("Try asking")
                .accessibilityAddTraits(.isHeader)
            ForEach(Self.starters) { starter in
                Button { onAsk(starter.question) } label: {
                    HStack(spacing: Theme.Space.l) {
                        IconCircle(systemImage: starter.systemImage)
                        Text(starter.question).font(.headline).multilineTextAlignment(.leading)
                    }
                    .card()
                }
                .buttonStyle(.card)
            }
            SectionFooter(
                "Everything stays on this iPhone. Beebo can make mistakes, so check what it says."
            )
        }
    }
}
