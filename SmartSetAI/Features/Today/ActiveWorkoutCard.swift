import SwiftUI

/// The workout in progress and its next set. Tapping it opens the workout, the only place where
/// sets are changed.
struct ActiveWorkoutCard: View {
    let workout: WorkoutSummary
    let nextSet: NextSet?
    let unit: WeightUnit
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                // The name goes above the time when the text is too large for one line.
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(workout.name).lineLimit(1)
                        Spacer()
                        timer
                    }
                    VStack(alignment: .leading) {
                        Text(workout.name)
                        timer
                    }
                }
                .font(.headline)
                if let nextSet {
                    NextSetDetails(set: nextSet, unit: unit)
                } else {
                    Text(message).heroTitleStyle()
                }
                PrimaryLabel(title: "Continue Workout", systemImage: "arrow.right")
            }
            .multilineTextAlignment(.leading)
            .heroCard()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("activeWorkout")
    }

    private var timer: some View {
        WorkoutTimer(startedAt: workout.startedAt, color: .white).fixedSize()
    }

    private var message: LocalizedStringKey {
        if workout.exerciseNames.isEmpty { return "No exercises yet" }
        return workout.setCount == 0 ? "No sets yet" : "All sets done"
    }
}
