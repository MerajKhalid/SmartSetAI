import SwiftUI

/// Weight suggestions from the app's own rules, for when the AI can't be used.
struct CoachFallbackView: View {
    let availability: CoachAvailability
    let suggestions: [CoachToolbox.Suggestion]
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                ScreenHeader(title: "Coach")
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
        case .available: "The coach is ready."
        case .deviceNotSupported: "Chatting with the coach needs an iPhone with Apple Intelligence."
        case .turnedOff:
            "To chat with the coach, turn on Apple Intelligence in the Settings app, under "
                + "Apple Intelligence & Siri."
        case .downloading: "The coach is still downloading. Check back in a little while."
        case .languageNotSupported: "The coach doesn't support your iPhone's language yet."
        }
    }
}
