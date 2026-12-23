import SwiftUI

/// The workout in progress, with a button that logs the next set without opening it.
struct ActiveWorkoutSection: View {
    let workout: WorkoutSummary
    let nextSet: NextSet?
    let unit: WeightUnit
    let onLog: () -> Void
    let onOpen: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                Button(action: onOpen) {
                    // The name goes above the time when the text is too large for one line.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Theme.Space.s) {
                            Text(workout.name).lineLimit(1)
                            Spacer()
                            elapsed
                        }
                        VStack(alignment: .leading) {
                            Text(workout.name)
                            elapsed
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.headline)
                    .frame(minHeight: Theme.minTapSize)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("activeWorkout")
                content.buttonStyle(.primaryOnHero)
            }
            .animation(reduceMotion ? nil : .snappy, value: nextSet)
            .heroRow()
        }
    }

    private var elapsed: some View {
        HStack(spacing: Theme.Space.s) {
            WorkoutTimer(startedAt: workout.startedAt, color: .white)
            Image(systemName: "chevron.right").imageScale(.small)
        }
        .fixedSize()
    }

    @ViewBuilder
    private var content: some View {
        if let nextSet {
            NextSetDetails(set: nextSet, unit: unit)
            if nextSet.canLog {
                Button("Done", systemImage: "checkmark", action: onLog)
                    .accessibilityLabel("Log set, \(nextSet.exerciseName) set \(nextSet.number)")
            } else {
                Button("Enter Weight and Reps", action: onOpen)
            }
        } else if workout.exerciseNames.isEmpty {
            Text("No exercises yet").font(.heroTitle)
            Button("Choose Exercises", action: onOpen)
        } else if workout.setCount == 0 {
            Text("No sets yet").font(.heroTitle)
            Button("Add Sets", action: onOpen)
        } else {
            Label("All sets done", systemImage: "checkmark.circle.fill").font(.heroTitle)
            Button("Review and Finish", action: onOpen)
        }
    }
}
