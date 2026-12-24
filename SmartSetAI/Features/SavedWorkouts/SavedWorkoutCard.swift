import SwiftUI

struct SavedWorkoutCard: View {
    let workout: SavedWorkoutSummary
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(workout.name).font(.title3.bold())
                    details
                        .font(.subheadline)
                        .foregroundStyle(.quiet)
                        .lineLimit(2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                // Decoration, which large text needs the room of.
                if !typeSize.isAccessibilitySize { IconCircle(systemImage: "dumbbell.fill") }
            }
            .card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("savedWorkout")
    }

    /// In large text, the names of all exercises would fill the screen.
    private var details: Text {
        if typeSize.isAccessibilitySize {
            return Text("^[\(workout.exercises.count) exercise](inflect: true)")
        }
        return Text(workout.exercises.map(\.name).formatted(.list(type: .and)))
    }
}
