import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class NextSetTests: XCTestCase {
    private var repository: FakeWorkoutRepository!

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    private func start(_ exercises: [(name: String, setCount: Int)]) throws -> WorkoutSession {
        let saved = try repository.createSaved("Plan", exercises)
        let id = try repository.startWorkout(fromSaved: saved, at: .now)
        return try XCTUnwrap(repository.workout(id: id))
    }

    private func fill(
        _ workout: WorkoutSession, exercise: Int, set: Int, kg: Double, reps: Int, done: Bool
    ) throws {
        try repository.updateSet(
            id: workout.sortedEntries[exercise].sortedSets[set].persistentModelID,
            weightKg: kg, reps: reps, isCompleted: done
        )
    }

    private func next(in workout: WorkoutSession) throws -> NextSet? {
        try NextSet.find(in: workout, previousSets: repository.previousSets)
    }

    func testStartsWithTheFirstSet() throws {
        let workout = try start([("Bench", 3), ("Row", 2)])
        try fill(workout, exercise: 0, set: 0, kg: 60, reps: 8, done: false)
        let next = try XCTUnwrap(next(in: workout))
        XCTAssertEqual(next.exerciseName, "Bench")
        XCTAssertEqual(next.number, 1)
        XCTAssertEqual(next.setCount, 3)
        XCTAssertEqual(next.weightKg, 60)
        XCTAssertEqual(next.reps, 8)
        XCTAssertTrue(next.canLog)
    }

    func testSkipsDoneSetsAndExercises() throws {
        let workout = try start([("Bench", 1), ("Row", 2)])
        try fill(workout, exercise: 0, set: 0, kg: 60, reps: 8, done: true)
        try fill(workout, exercise: 1, set: 0, kg: 50, reps: 8, done: true)
        let next = try XCTUnwrap(next(in: workout))
        XCTAssertEqual(next.exerciseName, "Row")
        XCTAssertEqual(next.number, 2)
    }

    func testNoneWhenAllDoneOrEmpty() throws {
        let workout = try start([("Bench", 1)])
        try fill(workout, exercise: 0, set: 0, kg: 60, reps: 8, done: true)
        XCTAssertNil(try next(in: workout))
        try repository.finishWorkout(id: workout.persistentModelID, at: .now)

        let empty = try repository.startWorkout(fromSaved: nil, at: .now)
        XCTAssertNil(try next(in: XCTUnwrap(repository.workout(id: empty))))
    }

    func testCannotLogMissingNumbers() throws {
        let workout = try start([("Bench", 1)])
        XCTAssertEqual(try next(in: workout)?.canLog, false)
        try fill(workout, exercise: 0, set: 0, kg: 0, reps: 8, done: false)
        XCTAssertEqual(try next(in: workout)?.canLog, false)
        try fill(workout, exercise: 0, set: 0, kg: 60, reps: 0, done: false)
        XCTAssertEqual(try next(in: workout)?.canLog, false)
    }

    func testBodyWeightNeedsOnlyReps() throws {
        let workout = try start([("Pushups", 1)])
        XCTAssertEqual(try next(in: workout)?.canLog, false)
        try fill(workout, exercise: 0, set: 0, kg: 0, reps: 12, done: false)
        XCTAssertEqual(try next(in: workout)?.canLog, true)
    }

    func testMadeUpExerciseDoneWithoutWeightBefore() throws {
        try repository.logWorkout(at: .now.addingTimeInterval(-86_400), [("My Dips", [(0, 10)])])
        let workout = try start([("My Dips", 1)])
        try fill(workout, exercise: 0, set: 0, kg: 0, reps: 10, done: false)
        XCTAssertEqual(try next(in: workout)?.canLog, true)
    }
}
