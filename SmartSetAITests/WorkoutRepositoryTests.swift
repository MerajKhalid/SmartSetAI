import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class WorkoutRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: SwiftDataWorkoutRepository!
    private let day1 = Date(timeIntervalSince1970: 1_750_000_000)
    private var day2: Date { day1.addingTimeInterval(86_400) }
    private var day3: Date { day1.addingTimeInterval(2 * 86_400) }

    override func setUp() async throws {
        container = try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        repository = SwiftDataWorkoutRepository(container: container)
    }

    override func tearDown() async throws {
        repository = nil
        container = nil
    }

    private func entries(_ id: PersistentIdentifier) throws -> [WorkoutExercise] {
        try XCTUnwrap(repository.workout(id: id)).sortedEntries
    }

    private func names(_ id: PersistentIdentifier) throws -> [String?] {
        try entries(id).map { $0.exercise?.name }
    }

    // MARK: Workouts

    func testStartingAWorkoutMakesItActive() throws {
        let id = try repository.startWorkout(named: "  Push Day ", at: day1)
        let workout = try XCTUnwrap(repository.activeWorkout())
        XCTAssertEqual(workout.persistentModelID, id)
        XCTAssertEqual(workout.name, "Push Day")
        XCTAssertEqual(workout.date, day1)
        XCTAssertNil(workout.endedAt)
    }

    func testBlankNameBecomesWorkout() throws {
        let id = try repository.startWorkout(named: " ", at: day1)
        XCTAssertEqual(try repository.workout(id: id)?.name, "Workout")
    }

    func testOnlyOneWorkoutCanBeActive() throws {
        _ = try repository.startWorkout(named: "Push Day", at: day1)
        XCTAssertThrowsError(try repository.startWorkout(named: "Legs", at: day1))
        XCTAssertEqual(try repository.workouts().count, 1)
    }

    func testTwoWorkoutsInOneDayNewestFirst() throws {
        try repository.logWorkout("Morning", at: day1, [])
        try repository.logWorkout("Evening", at: day1.addingTimeInterval(7200), [])
        XCTAssertEqual(try repository.workouts().map(\.name), ["Evening", "Morning"])
    }

    func testFinishingRecordsTheTimeAndDropsSetsNotDone() throws {
        let id = try repository.startWorkout(named: "Push Day", at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let entry = try entries(id)[0]
        try repository.addSet(toEntry: entry.persistentModelID)
        try repository.updateSet(
            id: entry.sortedSets[0].persistentModelID, weightKg: 60, reps: 8,
            lastRepDifficulty: 7, isCompleted: true
        )
        try repository.finishWorkout(id: id, at: day1.addingTimeInterval(1800))

        let workout = try XCTUnwrap(repository.workout(id: id))
        XCTAssertNil(try repository.activeWorkout())
        XCTAssertEqual(workout.endedAt, day1.addingTimeInterval(1800))
        XCTAssertEqual(workout.sets.map(\.reps), [8])
        XCTAssertEqual(workout.sets.first?.lastRepDifficulty, 7)
    }

    func testDeletingAWorkoutDeletesItsContentsButKeepsTheExercise() throws {
        let id = try repository.logWorkout("Push Day", at: day1, [("Bench", [(60, 8)])])
        try repository.deleteWorkout(id: id)
        XCTAssertTrue(try repository.workouts().isEmpty)
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<ExerciseSet>()).isEmpty)
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<WorkoutExercise>()).isEmpty)
        XCTAssertEqual(try repository.exercises().map(\.name), ["Bench"])
    }

    // MARK: Starting the same type again

    func testSameTypeCopiesExercisesAndLastWeightsAsSetsToDo() throws {
        try repository.logWorkout(
            "Push Day", at: day1, [("Bench", [(60, 8), (62.5, 6)]), ("Dips", [(0, 12)])]
        )
        let id = try repository.startWorkout(named: "push day", at: day2)
        XCTAssertEqual(try names(id), ["Bench", "Dips"])
        let bench = try entries(id)[0].sortedSets
        XCTAssertEqual(bench.map(\.weightKg), [60, 62.5])
        XCTAssertEqual(bench.map(\.reps), [8, 6])
        XCTAssertTrue(bench.allSatisfy { !$0.isCompleted })
    }

    func testDifferentTypeStartsEmpty() throws {
        try repository.logWorkout("Push Day", at: day1, [("Bench", [(60, 8)])])
        let id = try repository.startWorkout(named: "Legs", at: day2)
        XCTAssertTrue(try entries(id).isEmpty)
    }

    func testSkippedExerciseIsStillRememberedNextTime() throws {
        try repository.logWorkout("Push Day", at: day1, [("Bench", [(60, 8)])])
        let skipped = try repository.startWorkout(named: "Push Day", at: day2)
        try repository.finishWorkout(id: skipped, at: day2)
        let id = try repository.startWorkout(named: "Push Day", at: day3)
        XCTAssertEqual(try entries(id)[0].sortedSets.map(\.weightKg), [60])
    }

    func testLastTimePrefersTheSameTypeOverANewerWorkout() throws {
        try repository.logWorkout("Heavy", at: day1, [("Bench", [(100, 3)])])
        try repository.logWorkout("Light", at: day2, [("Bench", [(50, 15)])])
        let id = try repository.startWorkout(named: "Heavy", at: day3)
        XCTAssertEqual(try repository.previousSets(for: entries(id)[0]).map(\.weightKg), [100])
    }

    func testAddedExerciseUsesWeightsFromOtherWorkoutTypes() throws {
        try repository.logWorkout("Push Day", at: day1, [("Bench", [(60, 8)])])
        let id = try repository.startWorkout(named: "Full Body", at: day2)
        try repository.addExercise(named: "bench", toWorkout: id)
        XCTAssertEqual(try entries(id)[0].sortedSets.map(\.weightKg), [60])
    }

    // MARK: Exercises and sets

    func testExerciseNamesIgnoreCaseAndSpacesAndAreAddedOnce() throws {
        let id = try repository.startWorkout(named: "Push Day", at: day1)
        try repository.addExercise(named: "Bench Press", toWorkout: id)
        try repository.addExercise(named: " bench press ", toWorkout: id)
        XCTAssertEqual(try names(id), ["Bench Press"])
        XCTAssertEqual(try repository.exercises().count, 1)
    }

    func testBlankExerciseNameIsRejected() throws {
        let id = try repository.startWorkout(named: "Push Day", at: day1)
        XCTAssertThrowsError(try repository.addExercise(named: "  ", toWorkout: id))
        XCTAssertTrue(try repository.exercises().isEmpty)
    }

    func testExercisesAreSortedByName() throws {
        try repository.logWorkout("A", at: day1, [("Squat", []), ("bench", []), ("Deadlift", [])])
        XCTAssertEqual(try repository.exercises().map(\.name), ["bench", "Deadlift", "Squat"])
    }

    func testNewExerciseGetsOneBlankSetAndAddSetCopiesTheOneAbove() throws {
        let id = try repository.startWorkout(named: "Push Day", at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let entry = try entries(id)[0]
        XCTAssertEqual(entry.sortedSets.map(\.reps), [0])
        try repository.updateSet(
            id: entry.sortedSets[0].persistentModelID, weightKg: 60, reps: 8,
            lastRepDifficulty: 9, isCompleted: true
        )
        try repository.addSet(toEntry: entry.persistentModelID)
        try repository.addSet(toEntry: entry.persistentModelID)
        let sets = entry.sortedSets
        XCTAssertEqual(sets.map(\.weightKg), [60, 60, 60])
        XCTAssertEqual(sets.map(\.isCompleted), [true, false, false])
        XCTAssertEqual(sets.map(\.lastRepDifficulty), [9, nil, nil])
    }

    func testDeletingASetKeepsTheWorkoutAndExercise() throws {
        let id = try repository.logWorkout("Push Day", at: day1, [("Bench", [(60, 8)])])
        try repository.deleteSet(id: entries(id)[0].sortedSets[0].persistentModelID)
        XCTAssertEqual(try names(id), ["Bench"])
        XCTAssertTrue(try entries(id)[0].sortedSets.isEmpty)
    }

    func testRemovingAnExerciseRemovesOnlyItsSets() throws {
        let id = try repository.logWorkout(
            "Push Day", at: day1, [("Bench", [(60, 8)]), ("Dips", [(0, 12)])]
        )
        try repository.removeEntry(id: entries(id)[0].persistentModelID)
        XCTAssertEqual(try names(id), ["Dips"])
        XCTAssertEqual(try repository.workout(id: id)?.sets.map(\.reps), [12])
    }

    func testCompletedSetsAreOldestFirstAndLeaveOutSetsToDo() throws {
        try repository.logWorkout("B", at: day2, [("Bench", [(70, 5), (72, 5)])])
        try repository.logWorkout("A", at: day1, [("Bench", [(60, 8)])])
        _ = try repository.startWorkout(named: "B", at: day3)
        let bench = try XCTUnwrap(repository.exercises().first)
        XCTAssertEqual(
            try repository.completedSets(forExercise: bench.persistentModelID).map(\.weightKg),
            [60, 70, 72]
        )
    }

    /// Regression test: the app once crashed because nothing kept the container alive.
    func testRepositoryKeepsItsContainerAlive() throws {
        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        XCTAssertTrue(try repository.workouts().isEmpty)
    }
}
