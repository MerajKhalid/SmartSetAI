import SwiftUI

struct FinishedWorkoutCard: View {
    let workout: WorkoutSummary
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.l) {
                WorkoutSummaryRow(summary: workout, showsDate: false)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.done)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.card)
    }
}
