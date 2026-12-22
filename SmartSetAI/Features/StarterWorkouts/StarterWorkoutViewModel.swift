import Foundation
import Observation
import SwiftData

@Observable
final class StarterWorkoutViewModel {
    let workout: StarterWorkout
    /// False while another workout is in progress.
    private(set) var canStart = false
    /// True if the user has a saved workout with this name, which is started instead.
    private(set) var isSaved = false
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let library: ExerciseLibrary
    @ObservationIgnored private let now: () -> Date

    init(
        repository: any WorkoutRepository, workout: StarterWorkout,
        library: ExerciseLibrary = .bundled, now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.workout = workout
        self.library = library
        self.now = now
    }

    func load() {
        do {
            canStart = try repository.activeWorkout() == nil
            isSaved = try savedCopy() != nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// The equipment an exercise needs that the user doesn't have, if any.
    func missingEquipment(
        for exercise: PlannedExercise, available: AvailableEquipment
    ) -> Equipment? {
        library.exercise(named: exercise.name).map(\.equipment).flatMap {
            available[$0] ? nil : $0
        }
    }

    /// Saves the workout if needed, then starts it. Returns nil if it couldn't be started.
    func start() -> WorkoutLink? {
        do {
            // Checked before saving, so a workout that can't start isn't saved either.
            guard try repository.activeWorkout() == nil else {
                throw WorkoutRepositoryError.workoutAlreadyActive
            }
            if try savedCopy() == nil {
                try repository.saveWorkout(
                    id: nil, name: workout.name, exercises: workout.exercises
                )
            }
            guard let saved = try savedCopy() else { throw WorkoutRepositoryError.notFound }
            return WorkoutLink(
                id: try repository.startWorkout(fromSaved: saved.persistentModelID, at: now())
            )
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func savedCopy() throws -> SavedWorkout? {
        try repository.savedWorkouts().first {
            $0.name.compare(workout.name, options: .caseInsensitive) == .orderedSame
        }
    }
}
