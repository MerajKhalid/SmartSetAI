import SwiftUI

/// The buttons of a card that saves something, or what was chosen.
struct CoachCardActions: View {
    let card: CoachCard
    let viewModel: CoachViewModel
    let confirm: LocalizedStringKey
    let done: LocalizedStringKey

    var body: some View {
        switch card.state {
        case .waiting:
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text("Not saved yet").font(.subheadline).foregroundStyle(.secondary)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Theme.Space.s) { buttons }
                    VStack(spacing: Theme.Space.s) { buttons }
                }
            }
        case .done:
            Label(done, systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(.done)
        case .dismissed:
            Text("Dismissed").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Dismiss") { viewModel.dismiss(card) }.buttonStyle(.secondary)
        Button(confirm) { viewModel.confirm(card) }.buttonStyle(.primary)
    }
}
