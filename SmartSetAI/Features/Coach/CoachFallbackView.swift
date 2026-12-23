import SwiftUI

/// Weight suggestions from the app's own rules, for when the AI can't be used.
struct CoachFallbackView: View {
    let availability: CoachAvailability
    let suggestions: [CoachToolbox.Suggestion]
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        List {
            Section {
                Label(availability.explanation, systemImage: "info.circle")
            } footer: {
                Text("You still get weight suggestions, which don't need AI.")
            }
            if let advice = recovery.status.score?.advice {
                Section { RecoveryAdviceLabel(advice: advice) }
            }
            Section("Next weights") {
                if suggestions.isEmpty {
                    Text("Finish a workout to see what to lift next.").foregroundStyle(.secondary)
                }
                ForEach(suggestions) { suggestion in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(suggestion.exercise).font(.headline)
                        if let title = suggestion.title { Text(title) }
                        Text(suggestion.reason).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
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
