import SwiftUI

struct WatchWorkoutView: View {
    let model: WatchWorkoutModel

    var body: some View {
        NavigationStack {
            if let workout = model.workout {
                List {
                    VStack(alignment: .leading) {
                        WorkoutStatus(model: model, title: model.rest == nil ? "" : "Rest")
                        if let rest = model.rest {
                            Text(timerInterval: rest, countsDown: true)
                                .font(.figure)
                                .foregroundStyle(.accent)
                                .accessibilityLabel("Rest")
                        }
                    }
                    .listRowBackground(Color.clear)
                    ForEach(workout.exercises) { exercise in
                        NavigationLink(value: exercise.id) {
                            WatchExerciseRow(exercise: exercise)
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
}
