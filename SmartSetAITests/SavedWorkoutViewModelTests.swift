import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class SavedWorkoutViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    // MARK: Creating and editing

    func testNeedsANameAndAnExercise() {
        let editor = SavedWorkoutEditorViewModel(repository: repository)
        XCTAssertFalse(editor.canSave)
        editor.name = "Push Day"
        XCTAssertFalse(editor.canSave)
        editor.addExercise(named: "Bench")
        XCTAssertTrue(editor.canSave)
        editor.name = "  "
        XCTAssertFalse(editor.canSave)
        XCTAssertFalse(editor.save())
    }

    func testNewExercisesGetThreeSetsAndNoDuplicates() {
        let editor = SavedWorkoutEditorViewModel(repository: repository)
        for name in [" Bench ", "bench", " "] { editor.addExercise(named: name) }
        XCTAssertEqual(editor.exercises, [PlannedExercise(name: "Bench", setCount: 3)])
    }

    func testCreateThenEdit() throws {
        let editor = SavedWorkoutEditorViewModel(repository: repository)
        editor.name = "Push Day"
        editor.addExercise(named: "Bench")
        XCTAssertTrue(editor.save())

        let saved = SavedWorkoutSummary(try XCTUnwrap(repository.savedWorkouts().first))
        let second = SavedWorkoutEditorViewModel(repository: repository, editing: saved)
        XCTAssertFalse(second.isNew)
        XCTAssertEqual(second.name, "Push Day")
        second.exercises[0].setCount = 5
        XCTAssertTrue(second.save())
        XCTAssertEqual(try repository.savedWorkouts().count, 1)
        XCTAssertEqual(try repository.savedWorkouts()[0].items.map(\.setCount), [5])
    }

    func testFiltersStartFreshForEachWorkout() {
        let first = SavedWorkoutEditorViewModel(repository: repository)
        first.exerciseFilters.onlyAvailable = true
        let second = SavedWorkoutEditorViewModel(repository: repository)
        XCTAssertFalse(second.exerciseFilters.isFiltering)
    }

    func testDuplicateNameShowsAMessage() throws {
        try repository.createSaved("Push Day", [("Bench", 3)])
        let editor = SavedWorkoutEditorViewModel(repository: repository)
        editor.name = "push day"
        editor.addExercise(named: "Dips")
        XCTAssertFalse(editor.save())
        XCTAssertEqual(editor.errorMessage, "You already have a saved workout with this name.")
    }

    // MARK: Starting and deleting

    private func makeViewModel() throws -> SavedWorkoutViewModel {
        let id = try repository.createSaved("Push Day", [("Bench", 3)])
        let viewModel = SavedWorkoutViewModel(
            repository: repository, link: SavedWorkoutLink(id: id), now: { [start] in start }
        )
        viewModel.load()
        return viewModel
    }

    func testStarting() throws {
        let viewModel = try makeViewModel()
        XCTAssertTrue(viewModel.canStart)
        let link = try XCTUnwrap(viewModel.start())
        XCTAssertEqual(try repository.activeWorkout()?.persistentModelID, link.id)
        XCTAssertEqual(try repository.activeWorkout()?.date, start)
        viewModel.load()
        XCTAssertFalse(viewModel.canStart)
    }

    func testDeletingClosesTheScreen() throws {
        let viewModel = try makeViewModel()
        viewModel.delete()
        XCTAssertTrue(viewModel.isGone)
        XCTAssertTrue(try repository.savedWorkouts().isEmpty)
    }

    func testFailureShowsAMessage() throws {
        let viewModel = try makeViewModel()
        repository.shouldFail = true
        XCTAssertNil(viewModel.start())
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }

    // MARK: Replacing an exercise

    func testReplacingInTheEditorKeepsThePlaceAndSetCount() throws {
        let editor = SavedWorkoutEditorViewModel(repository: repository)
        editor.addExercise(named: "Barbell Squat")
        editor.addExercise(named: "Dips")
        editor.exercises[0].setCount = 5
        XCTAssertEqual(editor.missingEquipment(
            for: editor.exercises[0], available: AvailableEquipment(missing: [.barbell])
        ), .barbell)
        XCTAssertNil(editor.missingEquipment(for: editor.exercises[0], available: .everything))

        editor.replaceExercise(named: "Barbell Squat", with: "barbell squat")
        XCTAssertNil(editor.errorMessage)
        editor.replaceExercise(named: "Barbell Squat", with: "dips")
        XCTAssertEqual(editor.errorMessage, "This workout already has that exercise.")
        XCTAssertEqual(editor.exercises.map(\.name), ["Barbell Squat", "Dips"])
        editor.replaceExercise(named: "Barbell Squat", with: " Dumbbell Squat ")
        XCTAssertEqual(editor.exercises, [
            PlannedExercise(name: "Dumbbell Squat", setCount: 5),
            PlannedExercise(name: "Dips", setCount: 3),
        ])
    }
}
