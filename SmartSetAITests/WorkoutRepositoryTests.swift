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

    func testQuickWorkoutStartsEmptyAndActive() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        let workout = try XCTUnwrap(repository.activeWorkout())
        XCTAssertEqual(workout.persistentModelID, id)
        XCTAssertEqual(workout.name, "Quick Workout")
        XCTAssertEqual(workout.date, day1)
        XCTAssertNil(workout.endedAt)
        XCTAssertTrue(workout.entries.isEmpty)
    }

    func testDoingAQuickWorkoutDoesNotMakeItReusable() throws {
        try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        XCTAssertTrue(try repository.savedWorkouts().isEmpty)
        let next = try repository.startWorkout(fromSaved: nil, at: day2)
        XCTAssertTrue(try entries(next).isEmpty)
    }

    func testOnlyOneWorkoutCanBeActive() throws {
        _ = try repository.startWorkout(fromSaved: nil, at: day1)
        XCTAssertThrowsError(try repository.startWorkout(fromSaved: nil, at: day1))
        XCTAssertEqual(try repository.workouts().count, 1)
    }

    func testTwoWorkoutsInOneDayNewestFirst() throws {
        let evening = day1.addingTimeInterval(7200)
        try repository.logWorkout(at: day1, [])
        try repository.logWorkout(at: evening, [])
        XCTAssertEqual(try repository.workouts().map(\.date), [evening, day1])
    }

    func testFinishingRecordsTheTimeAndDropsSetsNotDone() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let entry = try entries(id)[0]
        try repository.addSet(toEntry: entry.persistentModelID)
        try repository.updateSet(
            id: entry.sortedSets[0].persistentModelID, weightKg: 60, reps: 8,
            isCompleted: true
        )
        try repository.finishWorkout(id: id, at: day1.addingTimeInterval(1800))

        let workout = try XCTUnwrap(repository.workout(id: id))
        XCTAssertNil(try repository.activeWorkout())
        XCTAssertEqual(workout.endedAt, day1.addingTimeInterval(1800))
        XCTAssertEqual(workout.sets.map(\.reps), [8])
    }

    func testDeletingAWorkoutDeletesItsContentsButKeepsTheExercise() throws {
        let id = try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        try repository.deleteWorkout(id: id)
        XCTAssertTrue(try repository.workouts().isEmpty)
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<ExerciseSet>()).isEmpty)
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<WorkoutExercise>()).isEmpty)
        XCTAssertEqual(try repository.exercises().map(\.name), ["Bench"])
    }

    // MARK: Saved workouts

    func testCreatingASavedWorkoutLogsNothing() throws {
        let id = try repository.createSaved("Push Day", [("Bench", 3), ("Dips", 2)])
        let saved = try XCTUnwrap(repository.savedWorkout(id: id))
        XCTAssertEqual(saved.sortedItems.map { $0.exercise?.name }, ["Bench", "Dips"])
        XCTAssertEqual(saved.sortedItems.map(\.setCount), [3, 2])
        XCTAssertTrue(try repository.workouts().isEmpty)
    }

    func testSavedNamesMustBeFilledInAndUnique() throws {
        let id = try repository.createSaved("Push Day", [("Bench", 3)])
        XCTAssertThrowsError(try repository.createSaved("  ", [("Bench", 3)]))
        XCTAssertThrowsError(try repository.createSaved("push day", [("Bench", 3)]))
        XCTAssertEqual(try repository.savedWorkouts().count, 1)
        // Saving a workout under its own name is fine.
        XCTAssertNoThrow(try repository.saveWorkout(id: id, name: "Push Day", exercises: []))
    }

    func testEditingReplacesTheContents() throws {
        let id = try repository.createSaved("Push Day", [("Bench", 3), ("Dips", 2)])
        try repository.saveWorkout(
            id: id, name: "Push A",
            exercises: [PlannedExercise(name: "Dips", setCount: 4), PlannedExercise(name: "Fly", setCount: 1)]
        )
        let saved = try XCTUnwrap(repository.savedWorkouts().first)
        XCTAssertEqual(try repository.savedWorkouts().count, 1)
        XCTAssertEqual(saved.name, "Push A")
        XCTAssertEqual(saved.sortedItems.map { $0.exercise?.name }, ["Dips", "Fly"])
        XCTAssertEqual(saved.sortedItems.map(\.setCount), [4, 1])
    }

    func testDeletingASavedWorkoutKeepsItsHistory() throws {
        let id = try repository.createSaved("Push Day", [("Bench", 1)])
        try repository.logWorkout(from: id, at: day1, [("Bench", [(60, 8)])])
        try repository.deleteSavedWorkout(id: id)
        XCTAssertTrue(try repository.savedWorkouts().isEmpty)
        XCTAssertEqual(try repository.workouts().map(\.name), ["Push Day"])
        XCTAssertEqual(try repository.workouts().first?.sets.map(\.weightKg), [60])
    }

    func testFirstTimeStartsWithBlankSets() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 3), ("Dips", 2)])
        let id = try repository.startWorkout(fromSaved: saved, at: day1)
        XCTAssertEqual(try repository.workout(id: id)?.name, "Push Day")
        XCTAssertEqual(try names(id), ["Bench", "Dips"])
        XCTAssertEqual(try entries(id).map { $0.sortedSets.map(\.reps) }, [[0, 0, 0], [0, 0]])
    }

    func testNextTimeFillsInLastWeightsAsSetsToDo() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 3)])
        try repository.logWorkout(from: saved, at: day1, [("Bench", [(60, 8), (62.5, 6)])])
        let id = try repository.startWorkout(fromSaved: saved, at: day2)
        let sets = try entries(id)[0].sortedSets
        XCTAssertEqual(sets.map(\.weightKg), [60, 62.5, 62.5])
        XCTAssertEqual(sets.map(\.reps), [8, 6, 6])
        XCTAssertTrue(sets.allSatisfy { !$0.isCompleted })
    }

    func testChangesDuringAWorkoutDoNotChangeTheSavedOne() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 1)])
        try repository.logWorkout(from: saved, at: day1, [("Bench", [(60, 8)]), ("Curl", [(10, 8)])])
        let id = try repository.startWorkout(fromSaved: saved, at: day2)
        XCTAssertEqual(try names(id), ["Bench"])
    }

    func testSkippedExerciseIsStillRememberedNextTime() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 1)])
        try repository.logWorkout(from: saved, at: day1, [("Bench", [(60, 8)])])
        try repository.logWorkout(from: saved, at: day2, [])
        let id = try repository.startWorkout(fromSaved: saved, at: day3)
        XCTAssertEqual(try entries(id)[0].sortedSets.map(\.weightKg), [60])
    }

    func testLastTimePrefersTheSameSavedWorkoutOverANewerOne() throws {
        let heavy = try repository.createSaved("Heavy", [("Bench", 1)])
        try repository.logWorkout(from: heavy, at: day1, [("Bench", [(100, 3)])])
        try repository.logWorkout(at: day2, [("Bench", [(50, 15)])])
        let id = try repository.startWorkout(fromSaved: heavy, at: day3)
        XCTAssertEqual(try repository.previousSets(for: entries(id)[0]).map(\.weightKg), [100])
    }

    func testLastTimeFallsBackToOtherWorkouts() throws {
        try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        let id = try repository.startWorkout(fromSaved: nil, at: day2)
        try repository.addExercise(named: "bench", toWorkout: id)
        XCTAssertEqual(try entries(id)[0].sortedSets.map(\.weightKg), [60])
    }

    func testHistoryIsNewestFirstAndPrefersTheSameSavedWorkout() throws {
        let heavy = try repository.createSaved("Heavy", [("Bench", 2)])
        try repository.logWorkout(from: heavy, at: day1, [("Bench", [(100, 3), (90, 5)])])
        try repository.logWorkout(from: heavy, at: day2, [("Bench", [(105, 3), (95, 5)])])
        try repository.logWorkout(at: day3, [("Bench", [(50, 15)])])
        let id = try repository.startWorkout(fromSaved: heavy, at: day3.addingTimeInterval(86_400))
        let history = try repository.history(for: entries(id)[0])
        XCTAssertEqual(history.workouts, [
            PastWorkout(
                date: day2, sets: [PastSet(weightKg: 105, reps: 3), PastSet(weightKg: 95, reps: 5)]
            ),
            PastWorkout(
                date: day1, sets: [PastSet(weightKg: 100, reps: 3), PastSet(weightKg: 90, reps: 5)]
            ),
        ])
        // Doing it elsewhere still counts as having trained recently.
        XCTAssertEqual(history.lastDone, day3)
    }

    func testHistoryFallsBackToOtherWorkoutsAndCanBeEmpty() throws {
        try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        let plan = try repository.createSaved("Plan", [("Bench", 1), ("Dips", 1)])
        let id = try repository.startWorkout(fromSaved: plan, at: day2)
        XCTAssertEqual(try repository.history(for: entries(id)[0]).workouts.map(\.date), [day1])
        XCTAssertEqual(try repository.history(for: entries(id)[1]), ExerciseHistory())
    }

    // MARK: Exercises and sets

    func testExerciseNamesIgnoreCaseAndSpacesAndAreAddedOnce() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        try repository.addExercise(named: "Bench Press", toWorkout: id)
        try repository.addExercise(named: " bench press ", toWorkout: id)
        XCTAssertEqual(try names(id), ["Bench Press"])
        XCTAssertEqual(try repository.exercises().count, 1)
    }

    func testBlankExerciseNameIsRejected() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        XCTAssertThrowsError(try repository.addExercise(named: "  ", toWorkout: id))
        XCTAssertTrue(try repository.exercises().isEmpty)
    }

    func testExercisesAreSortedByName() throws {
        try repository.logWorkout(at: day1, [("Squat", []), ("bench", []), ("Deadlift", [])])
        XCTAssertEqual(try repository.exercises().map(\.name), ["bench", "Deadlift", "Squat"])
    }

    func testNewExerciseGetsOneBlankSetAndAddSetCopiesTheOneAbove() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let entry = try entries(id)[0]
        XCTAssertEqual(entry.sortedSets.map(\.reps), [0])
        try repository.updateSet(
            id: entry.sortedSets[0].persistentModelID, weightKg: 60, reps: 8,
            isCompleted: true
        )
        try repository.addSet(toEntry: entry.persistentModelID)
        try repository.addSet(toEntry: entry.persistentModelID)
        let sets = entry.sortedSets
        XCTAssertEqual(sets.map(\.weightKg), [60, 60, 60])
        XCTAssertEqual(sets.map(\.isCompleted), [true, false, false])
    }

    func testDeletingASetKeepsTheWorkoutAndExercise() throws {
        let id = try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        try repository.deleteSet(id: entries(id)[0].sortedSets[0].persistentModelID)
        XCTAssertEqual(try names(id), ["Bench"])
        XCTAssertTrue(try entries(id)[0].sortedSets.isEmpty)
    }

    func testRemovingAnExerciseRemovesOnlyItsSets() throws {
        let id = try repository.logWorkout(
            at: day1, [("Bench", [(60, 8)]), ("Dips", [(0, 12)])]
        )
        try repository.removeEntry(id: entries(id)[0].persistentModelID)
        XCTAssertEqual(try names(id), ["Dips"])
        XCTAssertEqual(try repository.workout(id: id)?.sets.map(\.reps), [12])
    }

    func testCompletedSetsAreOldestFirstAndLeaveOutSetsToDo() throws {
        try repository.logWorkout(at: day2, [("Bench", [(70, 5), (72, 5)])])
        try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        _ = try repository.startWorkout(fromSaved: nil, at: day3)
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

    // MARK: Swapping an exercise

    func testSwappingKeepsThePlaceAndSetCountAndFillsInLastWeights() throws {
        try repository.logWorkout(at: day1, [("Dumbbell Press", [(20, 10), (22, 8)])])
        let saved = try repository.createSaved("Push", [("Bench", 3), ("Dips", 2)])
        let id = try repository.startWorkout(fromSaved: saved, at: day2)

        try repository.swapExercise(
            inEntry: entries(id)[0].persistentModelID, with: "Dumbbell Press"
        )

        XCTAssertEqual(try names(id), ["Dumbbell Press", "Dips"])
        let sets = try entries(id)[0].sortedSets
        XCTAssertEqual(sets.map(\.weightKg), [20, 22, 22])
        XCTAssertEqual(sets.map(\.reps), [10, 8, 8])
        XCTAssertFalse(sets.contains(where: \.isCompleted))
        XCTAssertEqual(try repository.workout(id: id)?.sets.count, 5)
        // The plan itself doesn't change.
        XCTAssertEqual(
            try repository.savedWorkout(id: saved)?.sortedItems.map { $0.exercise?.name },
            ["Bench", "Dips"]
        )
    }

    func testCannotSwapAStartedExercise() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        let entry = try entries(id)[0]
        try repository.updateSet(
            id: entry.sortedSets[0].persistentModelID, weightKg: 60, reps: 5, isCompleted: true
        )
        XCTAssertThrowsError(
            try repository.swapExercise(inEntry: entry.persistentModelID, with: "Dips")
        )
        XCTAssertEqual(try names(id), ["Bench"])
        XCTAssertEqual(try entries(id)[0].sortedSets.map(\.weightKg), [60])
    }

    func testCannotSwapWithAnExerciseAlreadyInTheWorkout() throws {
        let id = try repository.startWorkout(fromSaved: nil, at: day1)
        try repository.addExercise(named: "Bench", toWorkout: id)
        try repository.addExercise(named: "Dips", toWorkout: id)
        XCTAssertThrowsError(try repository.swapExercise(
            inEntry: entries(id)[0].persistentModelID, with: "dips"
        ))
        XCTAssertEqual(try names(id), ["Bench", "Dips"])
    }

    // MARK: Logging a set by name

    func testLoggingFillsThePlannedSetThenAddsMore() throws {
        let saved = try repository.createSaved("Push", [("Bench", 1)])
        let id = try repository.startWorkout(fromSaved: saved, at: day1)

        try repository.logSet(exerciseNamed: "bench", weightKg: 60, reps: 8)
        XCTAssertEqual(try entries(id)[0].sortedSets.count, 1)
        try repository.logSet(exerciseNamed: "Bench", weightKg: 65, reps: 6)

        let sets = try entries(id)[0].sortedSets
        XCTAssertEqual(sets.map(\.weightKg), [60, 65])
        XCTAssertEqual(sets.map(\.reps), [8, 6])
        XCTAssertTrue(sets.allSatisfy(\.isCompleted))
    }

    func testLoggingAddsAMissingExerciseWithOneSet() throws {
        try repository.logWorkout(at: day1, [("Dips", [(0, 10), (0, 9)])])
        let id = try repository.startWorkout(fromSaved: nil, at: day2)
        try repository.addExercise(named: "Bench", toWorkout: id)

        try repository.logSet(exerciseNamed: "Dips", weightKg: 5, reps: 7)

        XCTAssertEqual(try names(id), ["Bench", "Dips"])
        XCTAssertEqual(try entries(id)[1].sortedSets.map(\.reps), [7])
    }

    func testLoggingWithoutAWorkoutSavesNothing() throws {
        XCTAssertThrowsError(try repository.logSet(exerciseNamed: "Bench", weightKg: 60, reps: 8))
        XCTAssertTrue(try repository.exercises().isEmpty)
        XCTAssertTrue(try repository.workouts().isEmpty)
    }

    func testHistoryForAnExerciseLeavesOutTheWorkoutInProgress() throws {
        try repository.logWorkout(at: day1, [("Bench", [(60, 8)])])
        try repository.logWorkout(at: day2, [("Bench", [(65, 7)])])
        _ = try repository.startWorkout(fromSaved: nil, at: day3)
        try repository.logSet(exerciseNamed: "Bench", weightKg: 70, reps: 6)

        let bench = try XCTUnwrap(repository.exercises().first).persistentModelID
        let history = try repository.history(forExercise: bench)
        XCTAssertEqual(history.workouts.map { $0.sets.map(\.weightKg) }, [[65], [60]])
        XCTAssertEqual(history.lastDone, day2)
    }
}
