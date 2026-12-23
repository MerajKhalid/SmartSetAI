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

    // MARK: - Logging the next set

    /// Bench with two sets, both filled in from last time.
    private func startBench(now: @escaping () -> Date) throws -> TodayViewModel {
        let saved = try repository.createSaved("Push Day", [("Bench", 2)])
        try repository.logWorkout(
            from: saved, at: noon.addingTimeInterval(-86_400), [("Bench", [(60, 8), (60, 8)])]
        )
        let viewModel = TodayViewModel(repository: repository, now: now)
        _ = try repository.startWorkout(fromSaved: saved, at: noon)
        viewModel.load()
        return viewModel
    }

    func testLoggingMovesToTheNextSet() throws {
        var time = noon
        let viewModel = try startBench { time }
        XCTAssertEqual(viewModel.nextSet?.number, 1)
        viewModel.logNextSet()
        XCTAssertEqual(viewModel.nextSet?.number, 2)
        time += 60
        viewModel.logNextSet()
        XCTAssertNil(viewModel.nextSet)
        XCTAssertEqual(viewModel.loggedCount, 2)
        let sets = try XCTUnwrap(repository.activeWorkout()).sets
        XCTAssertTrue(sets.allSatisfy { $0.isCompleted && $0.weightKg == 60 && $0.reps == 8 })
    }

    func testDoubleTapLogsOnce() throws {
        var time = noon
        let viewModel = try startBench { time }
        viewModel.logNextSet()
        time += 0.3
        viewModel.logNextSet()
        XCTAssertEqual(viewModel.loggedCount, 1)
        XCTAssertEqual(viewModel.nextSet?.number, 2)
    }

    func testFailingToLogShowsAMessage() throws {
        let viewModel = try startBench { [noon] in noon }
        repository.shouldFail = true
        viewModel.logNextSet()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(viewModel.loggedCount, 0)
        XCTAssertEqual(viewModel.nextSet?.number, 1)
    }

    func testNothingIsLoggedWithoutNumbers() throws {
        let saved = try repository.createSaved("Push Day", [("Bench", 1)])
        _ = try repository.startWorkout(fromSaved: saved, at: noon)
        viewModel.load()
        viewModel.logNextSet()
        XCTAssertEqual(viewModel.loggedCount, 0)
    }
}
