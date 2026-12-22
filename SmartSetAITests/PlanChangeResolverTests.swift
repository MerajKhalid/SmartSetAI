import XCTest
@testable import SmartSetAI

@MainActor
final class PlanChangeResolverTests: XCTestCase {
    private let resolver = PlanChangeResolver(
        matcher: ExerciseMatcher(), logged: [], available: .everything
    )
    private var saved: [SavedWorkoutSummary] = []
    private var repository: FakeWorkoutRepository!

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
        try repository.createSaved("Leg Day", [("Barbell Squat", 3), ("Lying Leg Curls", 2)])
        saved = try repository.savedWorkouts().map { SavedWorkoutSummary($0) }
    }

    private func change(_ edits: WorkoutEdit...) throws -> [PlannedExercise] {
        try resolver.resolve(WorkoutChange(workoutName: "leg day", edits: edits), saved: saved).after
    }

    func testEachKindOfEdit() throws {
        let squat = PlannedExercise(name: "Barbell Squat", setCount: 3)
        let curls = PlannedExercise(name: "Lying Leg Curls", setCount: 2)
        XCTAssertEqual(
            try change(WorkoutEdit(action: .add, exercise: "Leg Press", newExercise: nil, sets: nil)),
            [squat, curls, PlannedExercise(name: "Leg Press", setCount: 3)]
        )
        XCTAssertEqual(
            try change(WorkoutEdit(action: .remove, exercise: "squats", newExercise: nil, sets: nil)),
            [curls]
        )
        // Swapping keeps the place and the number of sets.
        XCTAssertEqual(
            try change(
                WorkoutEdit(action: .swap, exercise: "squats", newExercise: "leg press", sets: nil)
            ),
            [PlannedExercise(name: "Leg Press", setCount: 3), curls]
        )
        XCTAssertEqual(
            try change(
                WorkoutEdit(action: .setCount, exercise: "leg curls", newExercise: nil, sets: 5)
            ),
            [squat, PlannedExercise(name: "Lying Leg Curls", setCount: 5)]
        )
    }

    func testBadEditsAreRefused() {
        let bad: [WorkoutEdit] = [
            WorkoutEdit(action: .remove, exercise: "Leg Press", newExercise: nil, sets: nil),
            WorkoutEdit(action: .remove, exercise: "leg press machine", newExercise: nil, sets: nil),
            WorkoutEdit(action: .add, exercise: "barbell squat", newExercise: nil, sets: 3),
            WorkoutEdit(action: .add, exercise: "zzz", newExercise: nil, sets: 3),
            WorkoutEdit(action: .swap, exercise: "squats", newExercise: nil, sets: nil),
            WorkoutEdit(action: .setCount, exercise: "squats", newExercise: nil, sets: nil),
            WorkoutEdit(action: .setCount, exercise: "squats", newExercise: nil, sets: 0),
            WorkoutEdit(action: .setCount, exercise: "squats", newExercise: nil, sets: 11),
            // Changes nothing.
            WorkoutEdit(action: .setCount, exercise: "squats", newExercise: nil, sets: 3),
        ]
        for edit in bad {
            XCTAssertThrowsError(try change(edit), "\(edit)") {
                XCTAssertTrue($0 is CoachRequestError)
            }
        }
    }

    func testCannotRemoveEverythingOrChangeAnUnknownWorkout() {
        XCTAssertThrowsError(try change(
            WorkoutEdit(action: .remove, exercise: "squats", newExercise: nil, sets: nil),
            WorkoutEdit(action: .remove, exercise: "curls", newExercise: nil, sets: nil)
        ))
        XCTAssertThrowsError(try resolver.resolve(
            WorkoutChange(workoutName: "Arms", edits: []), saved: saved
        )) { XCTAssertTrue($0.localizedDescription.contains("Leg Day")) }
    }

    func testNewWorkoutUsesRealNamesWithoutRepeats() throws {
        let plan = try resolver.resolve(
            NewWorkout(name: " Legs ", exercises: [
                NewWorkoutExercise(name: "barbell squats", sets: 4),
                NewWorkoutExercise(name: "Barbell Squat", sets: 3),
                NewWorkoutExercise(name: "leg press", sets: 3),
            ]),
            existingNames: ["Push"]
        )
        XCTAssertNil(plan.id)
        XCTAssertEqual(plan.name, "Legs")
        let names = plan.after.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
        XCTAssertTrue(names.contains("Barbell Squat"), "\(names)")
        XCTAssertTrue(names.contains("Leg Press"), "\(names)")
        XCTAssertTrue(names.allSatisfy { ExerciseLibrary.bundled.exercise(named: $0) != nil })
    }

    func testBadNewWorkoutsAreRefused() {
        let squat = NewWorkoutExercise(name: "Barbell Squat", sets: 3)
        let bad = [
            NewWorkout(name: " ", exercises: [squat]),
            NewWorkout(name: "leg day", exercises: [squat]),
            NewWorkout(name: "New", exercises: []),
            NewWorkout(name: "New", exercises: [NewWorkoutExercise(name: "zzz", sets: 3)]),
            NewWorkout(name: "New", exercises: [NewWorkoutExercise(name: "Leg Press", sets: 0)]),
        ]
        for workout in bad {
            XCTAssertThrowsError(try resolver.resolve(workout, existingNames: ["Leg Day"]))
        }
    }
}
