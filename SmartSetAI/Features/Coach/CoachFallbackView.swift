import SwiftUI

/// Weight suggestions from the app's own rules, for when the AI can't be used.
struct CoachFallbackView: View {
    let availability: CoachAvailability
    let suggestions: [CoachToolbox.Suggestion]
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                BeeboCard(mood: .asleep)
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Label(availability.explanation, systemImage: "info.circle").font(.headline)
                    Text("You still get weight suggestions, which don't need AI.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .card()
                if let advice = recovery.status.score?.advice {
                    RecoveryAdviceLabel(advice: advice).card()
                }
                SectionHeader("Next weights")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Theme.Space.l)
                if suggestions.isEmpty {
                    Text("Finish a workout to see what to lift next.")
                        .foregroundStyle(.secondary)
                        .card()
                }
                ForEach(suggestions) { suggestion in
                    SuggestionSummary(
                        exercise: suggestion.exercise, title: suggestion.title,
                        reason: suggestion.reason
                    )
                    .card()
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.bottom, Theme.Space.xl)
        }
    }
}

extension CoachAvailability {
    var explanation: String {
        switch self {
        case .available: "Beebo is ready."
        case .deviceNotSupported: "Chatting with Beebo needs an iPhone with Apple Intelligence."
        case .turnedOff:
            "To wake Beebo up, turn on Apple Intelligence in the Settings app, under "
                + "Apple Intelligence & Siri."
        case .downloading: "Beebo is still downloading. Check back in a little while."
        case .languageNotSupported: "Beebo doesn't speak your iPhone's language yet."
        }
    }
}
