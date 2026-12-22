import Foundation

/// A ready-made workout. Starting or customizing one turns it into a `SavedWorkout`.
struct StarterWorkout: Hashable, Identifiable {
    let name: String
    let summary: String
    let exercises: [PlannedExercise]

    var id: String { name }

    /// Exercise names must match the library exactly, which a test checks.
    private init(_ name: String, _ summary: String, _ exerciseNames: [String]) {
        self.name = name
        self.summary = summary
        exercises = exerciseNames.map { PlannedExercise(name: $0, setCount: 3) }
    }

    static let all = [
        StarterWorkout("Full Body", "The basics for every major muscle, in one session.", [
            "Barbell Squat", "Barbell Bench Press - Medium Grip", "Bent Over Barbell Row",
            "Dumbbell Shoulder Press", "Crunches",
        ]),
        StarterWorkout("Push Day", "Chest, shoulders and triceps.", [
            "Barbell Bench Press - Medium Grip", "Dumbbell Shoulder Press",
            "Incline Dumbbell Press", "Side Lateral Raise", "Triceps Pushdown",
        ]),
        StarterWorkout("Pull Day", "Back and biceps.", [
            "Wide-Grip Lat Pulldown", "Bent Over Barbell Row", "Seated Cable Rows",
            "Barbell Curl", "Hammer Curls",
        ]),
        StarterWorkout("Leg Day", "Quads, hamstrings and calves.", [
            "Barbell Squat", "Romanian Deadlift", "Leg Press", "Lying Leg Curls",
            "Standing Calf Raises",
        ]),
        StarterWorkout("Dumbbells Only", "Full body with just dumbbells and a bench.", [
            "Dumbbell Squat", "Dumbbell Bench Press", "One-Arm Dumbbell Row",
            "Stiff-Legged Dumbbell Deadlift", "Dumbbell Shoulder Press", "Dumbbell Bicep Curl",
        ]),
        StarterWorkout("Body Weight Only", "Full body with no weights. Pullups need a bar.", [
            "Pushups", "Bodyweight Squat", "Pullups", "Bodyweight Walking Lunge",
            "Butt Lift (Bridge)", "Crunches",
        ]),
    ]
}
