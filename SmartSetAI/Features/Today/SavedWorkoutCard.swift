import SwiftUI

struct SavedWorkoutCard: View {
    let workout: SavedWorkoutSummary
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(workout.name).font(.title3.bold())
                    Text(workout.exercises.map(\.name).formatted(.list(type: .and)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                IconCircle(systemImage: "dumbbell.fill")
            }
            .card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("savedWorkout")
    }
}
