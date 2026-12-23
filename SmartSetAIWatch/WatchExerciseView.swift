import SwiftUI

/// Shows the next set to do. Marking it done moves on to the one after.
struct WatchExerciseView: View {
    let model: WatchWorkoutModel
    let exerciseID: String

    var body: some View {
        // Looked up each time, as the exercise can change or be removed on the iPhone.
        if let exercise = model.workout?.exercises.first(where: { $0.id == exerciseID }) {
            ScrollView {
                WorkoutStatus(model: model)
                if let index = exercise.sets.firstIndex(where: { !$0.isCompleted }) {
                    let set = exercise.sets[index]
                    SetForm(
                        title: "Set \(index + 1) of \(exercise.sets.count)", set: set, unit: model.unit
                    ) {
                        model.markDone(set: set.id, weightKg: $0, reps: $1)
                    }
                    // Starts afresh when anything about the set changes on the iPhone.
                    .id("\(set.id) \(set.weightKg) \(set.reps) \(model.unit)")
                } else {
                    Label("All sets done", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .padding()
                }
            }
            .navigationTitle(exercise.name)
        } else {
            Text("This exercise is no longer in the workout.").foregroundStyle(.secondary)
        }
    }
}

private struct SetForm: View {
    let title: String
    let unit: WeightUnit
    let onDone: (_ weightKg: Double, _ reps: Int) -> Void
    @State private var input: SetInput

    init(
        title: String, set: WorkoutSnapshot.SetItem, unit: WeightUnit,
        onDone: @escaping (_ weightKg: Double, _ reps: Int) -> Void
    ) {
        self.title = title
        self.unit = unit
        self.onDone = onDone
        _input = State(initialValue: SetInput(set, unit: unit))
    }

    var body: some View {
        VStack {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            // The Digital Crown changes whichever of these was tapped last.
            Stepper(value: $input.weight, in: 0...SetInput.maxWeight, step: SetInput.weightStep) {
                Text(unit.format(kg: input.weightKg))
            }
            .accessibilityLabel("Weight")
            Stepper(value: $input.reps, in: 0...SetInput.maxReps) {
                Text("^[\(input.reps) rep](inflect: true)")
            }
            .accessibilityLabel("Reps")
            Button("Done") { onDone(input.weightKg, input.reps) }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(input.reps == 0)
        }
    }
}
