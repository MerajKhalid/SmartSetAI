import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class SavedChangeTests: XCTestCase {
    private var repository: SwiftDataWorkoutRepository!
    private var changes: [SavedChange] = []

    override func setUp() async throws {
        repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        changes = []
    }

    /// Starts a workout with two sets of squats, and only listens from then on.
    private func startWorkout() throws -> (id: PersistentIdentifier, sets: [ExerciseSet]) {
        let saved = try repository.createSaved("Legs", [("Squat", 2)])
        let id = try repository.startWorkout(fromSaved: saved, at: .now)
        repository.onChange = { [unowned self] in changes.append($0) }
        return (id, try repository.workout(id: id)!.sortedEntries[0].sortedSets)
    }

    private func update(_ set: ExerciseSet, isCompleted: Bool) throws {
        try repository.updateSet(
            id: set.persistentModelID, weightKg: 60, reps: 5, isCompleted: isCompleted
        )
    }

    func testRestsOnlyWhenASetBecomesDone() throws {
        let sets = try startWorkout().sets
        try update(sets[0], isCompleted: false)
        try update(sets[0], isCompleted: true)
        // Changing the numbers of a set that's already done isn't a new set.
        try update(sets[0], isCompleted: true)
        try update(sets[0], isCompleted: false)
        XCTAssertEqual(changes.map(\.shouldRest), [false, true, false, false])
    }

    func testNoRestAfterTheLastSet() throws {
        let sets = try startWorkout().sets
        try update(sets[0], isCompleted: true)
        try update(sets[1], isCompleted: true)
        XCTAssertEqual(changes.map(\.shouldRest), [true, false])
    }

    func testRestsAfterTheCoachLogsASet() throws {
        _ = try startWorkout()
        try repository.logSet(exerciseNamed: "Squat", weightKg: 60, reps: 5)
        XCTAssertEqual(changes.map(\.shouldRest), [true])
    }

    func testNoRestWhenEditingAPastWorkout() throws {
        let (id, sets) = try startWorkout()
        try update(sets[0], isCompleted: true)
        try repository.finishWorkout(id: id, at: .now)
        changes = []
        let entry = try repository.workout(id: id)!.sortedEntries[0]
        try repository.addSet(toEntry: entry.persistentModelID)
        try repository.addSet(toEntry: entry.persistentModelID)
        try update(entry.sortedSets[1], isCompleted: true)
        XCTAssertEqual(changes.map(\.shouldRest), [false, false, false])
    }

    func testFailedSavesReportNothing() throws {
        _ = try startWorkout()
        XCTAssertThrowsError(try repository.startWorkout(fromSaved: nil, at: .now))
        XCTAssertThrowsError(try repository.saveWorkout(id: nil, name: " ", exercises: []))
        XCTAssertThrowsError(
            try repository.logSet(exerciseNamed: " ", weightKg: 60, reps: 5)
        )
        XCTAssertTrue(changes.isEmpty)
    }
}
