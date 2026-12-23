import SwiftUI

struct RecoveryCard: View {
    let summary: String
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.l) {
                IconCircle(systemImage: "heart.fill")
                LabeledContent("Recovery", value: summary).font(.headline)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("recoveryRow")
    }
}
