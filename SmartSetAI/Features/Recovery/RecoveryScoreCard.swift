import SwiftUI

/// Today's score, or why there isn't one.
struct RecoveryScoreCard: View {
    let status: RecoveryStatus

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            if let score = status.score {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text("Today: \(score.level.text)").font(.headline)
                    StatBlock(
                        value: score.value.formatted(), label: "out of 100",
                        labelColor: .white.opacity(0.85)
                    )
                }
                ProgressView(value: Double(score.value), total: 100)
                    .tint(.white)
                    .scaleEffect(y: 1.5)
                    .accessibilityHidden(true)
            } else {
                Text(status.summary).heroTitleStyle()
                if let explanation = status.explanation {
                    Text(explanation).foregroundStyle(.white.opacity(0.85))
                }
            }
        }
        .heroCard()
    }
}
