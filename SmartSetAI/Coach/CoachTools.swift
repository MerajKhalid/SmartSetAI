import Foundation
import FoundationModels

// Thin wrappers that let the AI call `CoachToolbox`. Tools run in the background, so each one
// hops to the main actor, where the workout data lives.

extension CoachToolbox {
    var tools: [any Tool] {
        [
            HistoryTool(toolbox: self), RecommendationTool(toolbox: self),
            RecoveryTool(toolbox: self), LogSetTool(toolbox: self),
            SavedWorkoutsTool(toolbox: self), CreateWorkoutTool(toolbox: self),
            ChangeWorkoutTool(toolbox: self),
        ]
    }

    /// A mistake by the AI is returned as text so it can correct it. Other errors end the reply.
    fileprivate func answer(
        _ tool: String, _ action: (CoachToolbox) throws -> String
    ) throws -> String {
        // After New Chat, a tool still running must not add cards to the next conversation.
        try Task.checkCancellation()
        onToolCall?(tool)
        do {
            try countToolCall()
            return try action(self)
        } catch let error as CoachRequestError {
            return error.localizedDescription
        }
    }
}

nonisolated struct HistoryTool: Tool {
    let toolbox: CoachToolbox
    let name = "getWorkoutHistory"
    let description = "Gets recent workouts, or the recent sets of one exercise."

    @Generable
    struct Arguments {
        @Guide(description: "Exercise name. Leave out for all recent workouts.")
        var exercise: String?
    }

    @concurrent func call(arguments: Arguments) async throws -> String {
        try await toolbox.answer(name) { try $0.workoutHistory(exercise: arguments.exercise) }
    }
}

nonisolated struct RecommendationTool: Tool {
    let toolbox: CoachToolbox
    let name = "getProgressionRecommendation"
    let description = "Gets the weight to use for an exercise, and the reason."

    @Generable
    struct Arguments {
        @Guide(description: "Exercise name")
        var exercise: String
    }

    @concurrent func call(arguments: Arguments) async throws -> String {
        try await toolbox.answer(name) { try $0.progressionRecommendation(exercise: arguments.exercise) }
    }
}

nonisolated struct RecoveryTool: Tool {
    let toolbox: CoachToolbox
    let name = "getRecoveryStatus"
    let description = "Gets how recovered the user is."

    @Generable
    struct Arguments {}

    @concurrent func call(arguments: Arguments) async throws -> String {
        try await toolbox.answer(name) { try $0.recoveryStatus() }
    }
}

nonisolated struct LogSetTool: Tool {
    let toolbox: CoachToolbox
    let name = "logSet"
    let description = "Records a set the user says they just did, for them to confirm."

    @Generable
    struct Arguments {
        @Guide(description: "Exercise name")
        var exercise: String
        @Guide(description: "Weight lifted, or 0 for body weight")
        var weight: Double
        @Guide(description: "Unit of the weight", .anyOf(["lb", "kg"]))
        var unit: String
        @Guide(description: "Reps done. Leave out if the user didn't say how many.")
        var reps: Int?
    }

    @concurrent func call(arguments: Arguments) async throws -> String {
        try await toolbox.answer(name) {
            try $0.proposeSet(
                exercise: arguments.exercise, weight: arguments.weight,
                unit: WeightUnit(rawValue: arguments.unit) ?? $0.unit, reps: arguments.reps
            )
        }
    }
}

nonisolated struct SavedWorkoutsTool: Tool {
    let toolbox: CoachToolbox
    let name = "getSavedWorkouts"
    let description = "Lists the user's saved workouts and their exercises."

    @Generable
    struct Arguments {}

    @concurrent func call(arguments: Arguments) async throws -> String {
        try await toolbox.answer(name) { try $0.savedWorkouts() }
    }
}

nonisolated struct CreateWorkoutTool: Tool {
    let toolbox: CoachToolbox
    let name = "createWorkout"
    let description = "Suggests a new saved workout, for the user to confirm."

    @concurrent func call(arguments: NewWorkout) async throws -> String {
        try await toolbox.answer(name) { try $0.propose(arguments) }
    }
}

nonisolated struct ChangeWorkoutTool: Tool {
    let toolbox: CoachToolbox
    let name = "changeWorkout"
    let description = "Suggests changes to an existing saved workout, for the user to confirm."

    @concurrent func call(arguments: WorkoutChange) async throws -> String {
        try await toolbox.answer(name) { try $0.propose(arguments) }
    }
}
