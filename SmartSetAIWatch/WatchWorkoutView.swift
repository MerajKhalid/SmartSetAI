import SwiftUI

struct WatchWorkoutView: View {
    let model: WatchWorkoutModel

    var body: some View {
        NavigationStack {
            if let workout = model.workout {
                List {
                    WorkoutStatus(model: model)
                    ForEach(workout.exercises) { exercise in
                        NavigationLink(value: exercise.id) {
                            VStack(alignment: .leading) {
                                Text(exercise.name)
                                Text(progress(exercise))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    if workout.exercises.isEmpty {
                        Text("Add exercises on your iPhone.").foregroundStyle(.secondary)
                    }
                    if model.isWaitingForPhone {
                        Label("Waiting for iPhone", systemImage: "iphone.slash")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle(workout.name)
                .navigationDestination(for: String.self) { id in
                    WatchExerciseView(model: model, exerciseID: id)
                }
            } else {
                ContentUnavailableView(
                    "No workout", systemImage: "dumbbell",
                    description: Text("Start a workout on your iPhone.")
                )
            }
        }
    }

    private func progress(_ exercise: WorkoutSnapshot.ExerciseItem) -> String {
        "\(exercise.sets.filter(\.isCompleted).count) of \(exercise.sets.count) sets done"
    }
}

/// The heart rate, and the time left to rest.
struct WorkoutStatus: View {
    let model: WatchWorkoutModel

    var body: some View {
        HStack {
            Label {
                Text(model.heartRate.map(String.init) ?? "--")
            } icon: {
                Image(systemName: model.recordingFailed ? "heart.slash" : "heart.fill")
                    .foregroundStyle(.red)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(heartRateLabel)
            Spacer()
            if let rest = model.rest {
                Text(timerInterval: rest, countsDown: true)
                    .foregroundStyle(.accent)
                    .multilineTextAlignment(.trailing)
                    .accessibilityLabel("Rest")
            }
        }
        .font(.headline)
        .monospacedDigit()
    }

    private var heartRateLabel: String {
        if let rate = model.heartRate { return "Heart rate \(rate)" }
        return model.recordingFailed ? "Heart rate not available" : "Measuring heart rate"
    }
}
