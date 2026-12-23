import SwiftUI

extension View {
    /// Lets a navigation stack open workouts and exercises.
    /// - Parameter zoom: Where the tapped cards are, if a workout should grow out of its card.
    func workoutDestinations(
        repository: any WorkoutRepository, zoom: Namespace.ID? = nil
    ) -> some View {
        navigationDestination(for: WorkoutLink.self) { link in
            WorkoutView(repository: repository, workout: link)
                .zoomTransition(from: link.id, in: zoom)
        }
        .navigationDestination(for: ExerciseLink.self) { link in
            ExerciseDetailView(repository: repository, exercise: link)
        }
    }
}
