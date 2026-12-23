import SwiftUI

/// Opens the list of starter workouts.
struct StarterWorkoutsLink: Hashable {}

struct StarterWorkoutsView: View {
    var body: some View {
        List(StarterWorkout.all) { workout in
            NavigationLink(value: workout) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.name).font(.headline)
                    Text(workout.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Backdrop())
        .navigationTitle("Starter Workouts")
    }
}
