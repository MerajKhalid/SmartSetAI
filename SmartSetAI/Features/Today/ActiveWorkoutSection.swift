import SwiftUI

/// The workout in progress, with a button that logs the next set without opening it.
struct ActiveWorkoutSection: View {
    let workout: WorkoutSummary
    let nextSet: NextSet?
    let unit: WeightUnit
    let onLog: () -> Void
    let onOpen: () -> Void

    var body: some View {
        Section {
            NavigationLink(value: WorkoutLink(id: workout.id)) {
                HStack {
                    Text(workout.name).font(.headline)
                    Spacer()
                    WorkoutTimer(startedAt: workout.startedAt).font(.headline)
                }
            }
            .accessibilityIdentifier("activeWorkout")
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                if let nextSet {
                    NextSetDetails(set: nextSet, unit: unit)
                    if nextSet.canLog {
                        Button("Done", action: onLog)
                            .accessibilityLabel(
                                "Log set, \(nextSet.exerciseName) set \(nextSet.number)"
                            )
                    } else {
                        Button("Enter Weight and Reps", action: onOpen)
                    }
                } else if workout.exerciseNames.isEmpty {
                    Text("No exercises yet.").foregroundStyle(.secondary)
                    Button("Choose Exercises", action: onOpen)
                } else if workout.setCount == 0 {
                    Text("No sets yet.").foregroundStyle(.secondary)
                    Button("Add Sets", action: onOpen)
                } else {
                    Label("All sets done", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.done)
                    Button("Review and Finish", action: onOpen)
                }
            }
            .buttonStyle(.primary)
            .padding(.vertical, Theme.Space.s)
        } header: {
            SectionHeader("In progress")
        }
        .listRowSeparator(.hidden)
    }
}
