import FoundationModels

// What the AI fills in to suggest a workout. Nonisolated because the AI runs its tools in the
// background, off the main actor.

@Generable
nonisolated struct NewWorkout {
    @Guide(description: "Short name, such as Leg Day")
    var name: String
    @Guide(
        description: "Exercises in order. 4 to 6, unless the user wants another number.",
        .count(1...10)
    )
    var exercises: [NewWorkoutExercise]
}

@Generable
nonisolated struct NewWorkoutExercise {
    @Guide(description: "Common exercise name, with its equipment, such as Dumbbell Squat")
    var name: String
    @Guide(description: "Number of sets", .range(1...10))
    var sets: Int
}

/// A list of small steps rather than the whole new workout, so the AI can't lose an exercise by
/// forgetting to repeat it.
@Generable
nonisolated struct WorkoutChange {
    @Guide(description: "Name of the saved workout to change")
    var workoutName: String
    @Guide(description: "Only what the user asked for, usually one edit", .minimumCount(1), .maximumCount(10))
    var edits: [WorkoutEdit]
}

@Generable
nonisolated struct WorkoutEdit {
    var action: WorkoutEditAction
    @Guide(description: "The exercise to add, remove, swap out or change")
    var exercise: String
    @Guide(description: "Only for swap: the exercise to use instead. A swap is a single edit.")
    var newExercise: String?
    @Guide(description: "Only for add and setCount: number of sets", .range(1...10))
    var sets: Int?
}

@Generable
nonisolated enum WorkoutEditAction {
    case add, remove, swap, setCount
}
