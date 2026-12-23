import SwiftUI

/// Opens the folder of saved workouts.
struct SavedWorkoutsLink: Hashable {}

struct SavedWorkoutsView: View {
    let workouts: [SavedWorkoutSummary]
    let zoom: Namespace.ID
    let onOpen: (SavedWorkoutSummary) -> Void
    let onCreate: () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Space.l) {
                ForEach(workouts) { workout in
                    SavedWorkoutCard(workout: workout) { onOpen(workout) }
                        .zoomSource(id: workout.id, in: zoom)
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Backdrop())
        .overlay {
            if workouts.isEmpty {
                ContentUnavailableView {
                    Label("No Saved Workouts", systemImage: "folder")
                } description: {
                    Text("Create a workout once, then start it whenever you like.")
                } actions: {
                    Button("Create Workout", action: onCreate).buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Saved Workouts")
        .toolbar {
            if !workouts.isEmpty {
                Button("Create Workout", systemImage: "plus", action: onCreate)
            }
        }
    }
}
