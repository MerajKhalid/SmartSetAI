import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class WorkoutRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: SwiftDataWorkoutRepository!
    private let morning = Date(timeIntervalSince1970: 1_750_000_000) // 15:06 UTC
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    override func setUp() async throws {
        container = try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        repository = SwiftDataWorkoutRepository(container: container, calendar: utc)
    }

    override func tearDown() async throws {
        repository = nil
        container = nil
    }

    private func add(_ name: String = "Squat", kg: Double = 100, at date: Date) throws {
        try repository.addSet(
            exerciseName: name, weightKg: kg, reps: 5, lastRepDifficulty: 8, date: date
        )
    }

    func testSameNameIgnoringCaseAndSpacesIsOneExercise() throws {
        let first = try repository.findOrCreateExercise(named: "Bench Press")
        let second = try repository.findOrCreateExercise(named: "  bench press ")
        XCTAssertTrue(first === second)
        XCTAssertEqual(try repository.exercises().map(\.name), ["Bench Press"])
    }

    func testBlankNameIsRejectedAndSavesNothing() throws {
        XCTAssertThrowsError(try add("   ", at: morning))
        XCTAssertTrue(try repository.exercises().isEmpty)
        XCTAssertTrue(try repository.sessions().isEmpty)
    }

    func testExercisesAreSortedByName() throws {
        for name in ["Squat", "bench", "Deadlift"] {
            _ = try repository.findOrCreateExercise(named: name)
        }
        XCTAssertEqual(try repository.exercises().map(\.name), ["bench", "Deadlift", "Squat"])
    }

    func testAddSetStoresAllValues() throws {
        try add(kg: 61.25, at: morning)
        let set = try XCTUnwrap(repository.session(on: morning)?.sets.first)
        XCTAssertEqual(set.weightKg, 61.25)
        XCTAssertEqual(set.reps, 5)
        XCTAssertEqual(set.lastRepDifficulty, 8)
        XCTAssertEqual(set.date, morning)
        XCTAssertEqual(set.exercise?.name, "Squat")
    }

    func testSameDaySharesASession() throws {
        try add(at: morning)
        try add(at: morning.addingTimeInterval(3600))
        XCTAssertEqual(try repository.sessions().count, 1)
        XCTAssertEqual(try repository.session(on: morning)?.sets.count, 2)
    }

    func testDifferentDaysGetSeparateSessionsNewestFirst() throws {
        let nextDay = morning.addingTimeInterval(86_400)
        try add(at: morning)
        try add(at: nextDay)
        XCTAssertEqual(
            try repository.sessions().map(\.date),
            [utc.startOfDay(for: nextDay), utc.startOfDay(for: morning)]
        )
    }

    func testSetsForExerciseAreOldestFirstAndExcludeOthers() throws {
        try add(kg: 110, at: morning.addingTimeInterval(60))
        try add(kg: 100, at: morning)
        try add("Row", kg: 50, at: morning)
        let squat = try repository.findOrCreateExercise(named: "Squat")
        let sets = try repository.sets(forExercise: squat.persistentModelID)
        XCTAssertEqual(sets.map(\.weightKg), [100, 110])
    }

    func testDeletingLastSetRemovesSessionButKeepsExercise() throws {
        try add(at: morning)
        try add(at: morning.addingTimeInterval(60))
        for expectedSessions in [1, 0] {
            let set = try XCTUnwrap(repository.session(on: morning)?.sets.first)
            try repository.deleteSet(id: set.persistentModelID)
            XCTAssertEqual(try repository.sessions().count, expectedSessions)
        }
        XCTAssertTrue(try container.mainContext.fetch(FetchDescriptor<ExerciseSet>()).isEmpty)
        XCTAssertEqual(try repository.exercises().count, 1)
    }

    /// Regression test: the app once crashed because nothing kept the container alive.
    func testRepositoryKeepsItsContainerAlive() throws {
        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        XCTAssertTrue(try repository.sessions().isEmpty)
    }
}
