import XCTest
@testable import SmartSetAI

@MainActor
final class TodayViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private var viewModel: TodayViewModel!
    private let noon = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
        viewModel = TodayViewModel(repository: repository, now: { [noon] in noon })
    }

    func testStartsEmpty() {
        viewModel.load()
        XCTAssertNil(viewModel.active)
        XCTAssertTrue(viewModel.finished.isEmpty)
        XCTAssertTrue(viewModel.saved.isEmpty)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testStartingAWorkoutShowsItInProgress() throws {
        let link = try XCTUnwrap(viewModel.startQuickWorkout())
        XCTAssertEqual(viewModel.active?.id, link.id)
        XCTAssertEqual(viewModel.active?.name, "Quick Workout")
        XCTAssertEqual(viewModel.active?.startedAt, noon)
    }

    func testFinishedShowsOnlyToday() throws {
        try repository.logWorkout(at: noon.addingTimeInterval(-3 * 86_400), [])
        try repository.logWorkout(at: noon.addingTimeInterval(-3600), [])
        viewModel.load()
        XCTAssertEqual(viewModel.finished.map(\.startedAt), [noon.addingTimeInterval(-3600)])
        XCTAssertEqual(viewModel.finished.first?.duration, 3600)
    }

    func testTheDateMovesOnWhenLeftOpenOvernight() {
        var time = noon
        let viewModel = TodayViewModel(repository: repository, now: { time })
        time = noon.addingTimeInterval(86_400)
        viewModel.load()
        XCTAssertEqual(viewModel.today, time)
    }

    func testListsOnlyWorkoutsTheUserCreated() throws {
        try repository.createSaved("Push Day", [("Bench", 3)])
        try repository.createSaved("Legs", [("Squat", 5)])
        try repository.logWorkout(at: noon, [("Row", [(50, 8)])])
        viewModel.load()
        XCTAssertEqual(viewModel.saved.map(\.name), ["Legs", "Push Day"])
        XCTAssertEqual(
            viewModel.saved[0].exercises, [PlannedExercise(name: "Squat", setCount: 5)]
        )
    }

    func testFailuresShowAMessage() {
        repository.shouldFail = true
        XCTAssertNil(viewModel.startQuickWorkout())
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }

    func testShowsTheNextSetOfTheWorkoutInProgress() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 2)])
        _ = try repository.startWorkout(fromSaved: saved, at: noon)
        viewModel.load()
        XCTAssertEqual(viewModel.nextSet?.number, 1)
        let set = try XCTUnwrap(viewModel.nextSet)
        try repository.updateSet(id: set.id, weightKg: 60, reps: 8, isCompleted: true)
        viewModel.load()
        XCTAssertEqual(viewModel.nextSet?.number, 2)
    }
}
