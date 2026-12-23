import SwiftUI

/// Shows the next set to do, or the countdown while resting. Marking a set done moves on to the
/// one after.
struct WatchExerciseView: View {
    let model: WatchWorkoutModel
    let exerciseID: String
    /// When the rest that was left early began. That stays the same when the rest is made longer or
    /// shorter on the iPhone, so doing so doesn't bring it back.
    @State private var leftRest: Date?

    var body: some View {
        // Looked up each time, as the exercise can change or be removed on the iPhone.
        if let exercise = model.workout?.exercises.first(where: { $0.id == exerciseID }) {
            ScrollView {
                VStack(spacing: Theme.Space.s) {
                    if let rest = model.rest, rest.lowerBound != leftRest {
                        WorkoutStatus(model: model, title: "Rest")
                        WatchRestView(rest: rest) { leftRest = rest.lowerBound }
                    } else if let index = exercise.sets.firstIndex(where: { !$0.isCompleted }) {
                        let set = exercise.sets[index]
                        WorkoutStatus(
                            model: model, title: "Set \(index + 1) of \(exercise.sets.count)"
                        )
                        WatchSetForm(set: set, unit: model.unit) {
                            model.markDone(set: set.id, weightKg: $0, reps: $1)
                        }
                        // Starts afresh when anything about the set changes on the iPhone.
                        .id("\(set.id) \(set.weightKg) \(set.reps) \(model.unit)")
                    } else {
                        WorkoutStatus(model: model, title: "")
                        Label("All sets done", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.done)
                            .padding()
                    }
                }
            }
            .navigationTitle(exercise.name)
        } else {
            Text("This exercise is no longer in the workout.").foregroundStyle(.secondary)
        }
    }
}
