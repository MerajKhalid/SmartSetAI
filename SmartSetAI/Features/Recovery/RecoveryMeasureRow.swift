import SwiftUI

/// One thing the score is based on, with how well it did.
struct RecoveryMeasureRow: View {
    let measure: RecoveryScore.Measure

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(measure.title).font(.headline)
                Text(measure.detail).font(.subheadline).foregroundStyle(.secondary)
            }
            ProgressView(value: measure.score, total: 100).tint(.accent)
        }
        .padding(.vertical, Theme.Space.xs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(measure.title)
        .accessibilityValue("\(measure.detail), \(Int(measure.score.rounded())) out of 100")
    }
}
