import SwiftUI

/// Opens the list of starter workouts.
struct StarterWorkoutsLink: Hashable {}

struct StarterWorkoutsView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                ForEach(StarterWorkout.all) { workout in
                    NavigationLink(value: workout) {
                        HStack(spacing: Theme.Space.l) {
                            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                                Text(workout.name).font(.title3.bold())
                                Text(workout.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            IconCircle(systemImage: "dumbbell.fill")
                        }
                        .card()
                    }
                    .buttonStyle(.card)
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Backdrop())
        .navigationTitle("Starter Workouts")
    }
}
