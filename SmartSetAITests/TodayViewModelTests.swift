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
        XCTAssertTrue(viewModel.savedNames.isEmpty)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testStartingAWorkoutShowsItInProgress() throws {
        let link = try XCTUnwrap(viewModel.startWorkout(named: "Push Day"))
        XCTAssertEqual(viewModel.active?.id, link.id)
        XCTAssertEqual(viewModel.active?.name, "Push Day")
        XCTAssertEqual(viewModel.active?.startedAt, noon)
    }

    func testFinishedShowsOnlyToday() throws {
        try repository.logWorkout("Old", at: noon.addingTimeInterval(-3 * 86_400), [])
        try repository.logWorkout("New", at: noon.addingTimeInterval(-3600), [])
        viewModel.load()
        XCTAssertEqual(viewModel.finished.map(\.name), ["New"])
        XCTAssertEqual(viewModel.finished.first?.duration, 3600)
    }

    func testSavedNamesAreUniqueAndMostRecentFirst() throws {
        for (index, name) in ["Legs", "Push Day", "legs"].enumerated() {
            try repository.logWorkout(name, at: noon.addingTimeInterval(Double(index - 5) * 86_400), [])
        }
        viewModel.load()
        XCTAssertEqual(viewModel.savedNames, ["legs", "Push Day"])
    }

    func testFailuresShowAMessage() {
        repository.shouldFail = true
        XCTAssertNil(viewModel.startWorkout(named: "Push Day"))
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
