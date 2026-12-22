import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class StarterWorkoutTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    private func starter(_ name: String) throws -> StarterWorkout {
        try XCTUnwrap(StarterWorkout.all.first { $0.name == name })
    }

    private func makeViewModel(_ name: String = "Push Day") throws -> StarterWorkoutViewModel {
        let viewModel = StarterWorkoutViewModel(
            repository: repository, workout: try starter(name), now: { [start] in start }
        )
        viewModel.load()
        return viewModel
    }

    // MARK: The list

    func testEveryExerciseIsInTheLibraryOnce() {
        XCTAssertEqual(StarterWorkout.all.count, 6)
        XCTAssertEqual(Set(StarterWorkout.all.map(\.name)).count, 6)
        for workout in StarterWorkout.all {
            let names = workout.exercises.map(\.name)
            XCTAssertEqual(Set(names).count, names.count, workout.name)
            for name in names {
                XCTAssertEqual(ExerciseLibrary.bundled.exercise(named: name)?.name, name)
            }
        }
    }

    func testEquipmentSpecificWorkoutsUseOnlyThatEquipment() throws {
        for (name, equipment) in [
            ("Dumbbells Only", Equipment.dumbbell), ("Body Weight Only", .bodyOnly),
        ] {
            let used = try starter(name).exercises.compactMap {
                ExerciseLibrary.bundled.exercise(named: $0.name)?.equipment
            }
            XCTAssertEqual(Set(used), [equipment])
        }
    }

    func testMissingEquipment() throws {
        let viewModel = try makeViewModel()
        let bench = viewModel.workout.exercises[0]
        XCTAssertNil(viewModel.missingEquipment(for: bench, available: .everything))
        XCTAssertEqual(
            viewModel.missingEquipment(for: bench, available: .init(missing: [.barbell])), .barbell
        )
    }

    // MARK: Starting

    func testStartingSavesAndStartsIt() throws {
        let viewModel = try makeViewModel()
        XCTAssertTrue(viewModel.canStart)
        XCTAssertFalse(viewModel.isSaved)
        let link = try XCTUnwrap(viewModel.start())

        let saved = SavedWorkoutSummary(try XCTUnwrap(repository.savedWorkouts().first))
        XCTAssertEqual(saved.name, "Push Day")
        XCTAssertEqual(saved.exercises, viewModel.workout.exercises)
        let active = try XCTUnwrap(repository.activeWorkout())
        XCTAssertEqual(active.persistentModelID, link.id)
        XCTAssertEqual(active.sets.count, 15)
    }

    func testStartingUsesTheUsersOwnVersion() throws {
        try repository.createSaved("push day", [("Dips", 2)])
        let viewModel = try makeViewModel()
        XCTAssertTrue(viewModel.isSaved)
        XCTAssertNotNil(viewModel.start())
        XCTAssertEqual(try repository.savedWorkouts().count, 1)
        XCTAssertEqual(
            try repository.activeWorkout()?.sortedEntries.map { $0.exercise?.name }, ["Dips"]
        )
    }

    func testCannotStartDuringAnotherWorkout() throws {
        _ = try repository.startWorkout(fromSaved: nil, at: start)
        let viewModel = try makeViewModel()
        XCTAssertFalse(viewModel.canStart)
        XCTAssertNil(viewModel.start())
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(try repository.savedWorkouts().count, 0)
    }

    func testFailureShowsAMessage() throws {
        let viewModel = try makeViewModel()
        repository.shouldFail = true
        XCTAssertNil(viewModel.start())
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }

    // MARK: Customizing

    func testCustomizingFillsInANewWorkout() throws {
        let workout = try starter("Leg Day")
        let editor = SavedWorkoutEditorViewModel(repository: repository, startingWith: workout)
        XCTAssertTrue(editor.isNew)
        XCTAssertEqual(editor.name, "Leg Day")
        XCTAssertEqual(editor.exercises, workout.exercises)
        XCTAssertTrue(editor.save())

        let again = SavedWorkoutEditorViewModel(repository: repository, startingWith: workout)
        XCTAssertFalse(again.save())
        XCTAssertEqual(again.errorMessage, "You already have a saved workout with this name.")
        again.name = "My Leg Day"
        XCTAssertTrue(again.save())
        XCTAssertEqual(try repository.savedWorkouts().count, 2)
    }
}
