import Foundation
import SwiftData

/// A checked change to a saved workout, waiting for the user to apply it.
struct PlanProposal: Equatable {
    /// Nil for a new workout.
    let id: PersistentIdentifier?
    let name: String
    /// Empty for a new workout.
    let before: [PlannedExercise]
    let after: [PlannedExercise]
}

/// A mistake in what the AI asked for, worded so that it can correct itself.
struct CoachRequestError: LocalizedError, Equatable {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Checks what the AI suggested and turns it into real exercises.
struct PlanChangeResolver {
    static let setLimits = 1...10
    static let defaultSets = 3

    let matcher: ExerciseMatcher
    /// Names of exercises the user has logged or saved.
    let logged: [String]
    let available: AvailableEquipment

    func resolve(_ workout: NewWorkout, existingNames: [String]) throws -> PlanProposal {
        let name = workout.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw CoachRequestError("The workout needs a name.") }
        guard !existingNames.contains(where: { ExerciseMatcher.isSame($0, name) }) else {
            throw CoachRequestError(
                "A saved workout is already called \(name). Use another name, or changeWorkout."
            )
        }
        var exercises: [PlannedExercise] = []
        for exercise in workout.exercises {
            let found = try realName(exercise.name)
            // Two suggestions can turn out to be the same exercise. Keeps the first.
            guard !exercises.contains(where: { ExerciseMatcher.isSame($0.name, found) }) else {
                continue
            }
            exercises.append(PlannedExercise(name: found, setCount: try sets(exercise.sets)))
        }
        guard !exercises.isEmpty else { throw CoachRequestError("Add at least one exercise.") }
        return PlanProposal(id: nil, name: name, before: [], after: exercises)
    }

    func resolve(_ change: WorkoutChange, saved: [SavedWorkoutSummary]) throws -> PlanProposal {
        guard let workout = saved.first(where: {
            ExerciseMatcher.isSame($0.name, change.workoutName)
        }) else {
            let names = saved.map(\.name).joined(separator: ", ")
            throw CoachRequestError(
                "No saved workout is called \(change.workoutName). "
                    + (names.isEmpty ? "There are none yet." : "Saved workouts: \(names).")
            )
        }
        var exercises = workout.exercises
        for edit in change.edits { try apply(edit, to: &exercises) }
        guard !exercises.isEmpty else {
            throw CoachRequestError("A workout needs at least one exercise.")
        }
        guard exercises != workout.exercises else {
            throw CoachRequestError("That wouldn't change anything.")
        }
        return PlanProposal(
            id: workout.id, name: workout.name, before: workout.exercises, after: exercises
        )
    }

    private func apply(_ edit: WorkoutEdit, to exercises: inout [PlannedExercise]) throws {
        switch edit.action {
        case .add:
            let name = try newName(edit.exercise, for: exercises)
            exercises.append(
                PlannedExercise(name: name, setCount: try sets(edit.sets ?? Self.defaultSets))
            )
        case .remove:
            exercises.remove(at: try index(of: edit.exercise, in: exercises))
        case .swap:
            guard let replacement = edit.newExercise else {
                throw CoachRequestError("Say which exercise to use instead of \(edit.exercise).")
            }
            let index = try index(of: edit.exercise, in: exercises)
            exercises[index].name = try newName(replacement, for: exercises)
        case .setCount:
            guard let count = edit.sets else {
                throw CoachRequestError("Say how many sets of \(edit.exercise) to do.")
            }
            exercises[try index(of: edit.exercise, in: exercises)].setCount = try sets(count)
        }
    }

    private func realName(_ text: String) throws -> String {
        guard let name = matcher.best(text, logged: logged, available: available) else {
            throw CoachRequestError("There's no exercise called \(text). Try a more common name.")
        }
        return name
    }

    private func newName(_ text: String, for exercises: [PlannedExercise]) throws -> String {
        let name = try realName(text)
        guard !exercises.contains(where: { ExerciseMatcher.isSame($0.name, name) }) else {
            throw CoachRequestError("The workout already has \(name).")
        }
        return name
    }

    private func index(of text: String, in exercises: [PlannedExercise]) throws -> Int {
        let names = exercises.map(\.name)
        // Only looks inside this workout.
        switch matcher.match(text, inWorkout: names) {
        case .one(let name):
            if let index = names.firstIndex(of: name) { return index }
        case .several(let found) where found.allSatisfy(names.contains):
            throw CoachRequestError("Ask the user which one: \(found.joined(separator: ", ")).")
        default: break
        }
        throw CoachRequestError(
            "\(text) isn't in this workout. It has: \(names.joined(separator: ", "))."
        )
    }

    private func sets(_ count: Int) throws -> Int {
        guard Self.setLimits.contains(count) else {
            throw CoachRequestError("Use 1 to 10 sets, not \(count).")
        }
        return count
    }
}
