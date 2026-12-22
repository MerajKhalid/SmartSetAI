import SwiftUI

extension View {
    /// Lets a navigation stack open workouts and exercises.
    func workoutDestinations(repository: any WorkoutRepository) -> some View {
        navigationDestination(for: WorkoutLink.self) { link in
            WorkoutView(repository: repository, workout: link)
        }
        .navigationDestination(for: ExerciseLink.self) { link in
            ExerciseDetailView(repository: repository, exercise: link)
        }
    }
}
