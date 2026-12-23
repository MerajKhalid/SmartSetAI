import Foundation

/// How to film an exercise. Each exercise the form check supports says where the camera goes.
nonisolated struct FormGuide: Equatable, Sendable {
    /// What to do before starting, in order.
    let steps: [String]

    private static let squat = FormGuide(steps: [
        "Stand your phone upright at knee height, for example on a bench or box.",
        "Stand about 3 meters in front of it, facing the screen. Leave some space above your head "
            + "and below your feet.",
        "Tap Start, get into place and stand still for a moment. Then begin your set.",
    ])

    /// Listed one by one, because many other exercises with squat in their name, such as split
    /// squats, move differently and would be judged wrongly.
    static let squats = [
        "Squat", "Bodyweight Squat", "Barbell Squat", "Barbell Full Squat", "Front Barbell Squat",
        "Dumbbell Squat", "Olympic Squat",
    ]

    /// Nil when the exercise can't be checked.
    static func guide(forExerciseNamed name: String) -> FormGuide? {
        squats.contains { $0.compare(name, options: .caseInsensitive) == .orderedSame }
            ? squat : nil
    }
}
