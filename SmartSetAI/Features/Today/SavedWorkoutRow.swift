import SwiftUI

struct SavedWorkoutRow: View {
    let workout: SavedWorkoutSummary

    var body: some View {
        NavigationLink(value: SavedWorkoutLink(id: workout.id)) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(workout.name).font(.title3.bold())
                Text(workout.exercises.map(\.name).formatted(.list(type: .and)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .padding(.vertical, Theme.Space.xs)
        }
        .accessibilityIdentifier("savedWorkout")
    }
}
