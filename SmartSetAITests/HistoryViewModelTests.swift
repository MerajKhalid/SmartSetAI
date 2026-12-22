import XCTest
@testable import SmartSetAI

@MainActor
final class HistoryViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let day1 = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    func testFinishedWorkoutsAreSummarizedNewestFirst() throws {
        try repository.logWorkout(from: repository.createSaved("Legs", [("Squat", 1)]), at: day1, [("Squat", [(100, 5)])])
        try repository.logWorkout(
            at: day1.addingTimeInterval(86_400),
            [("Row", [(50, 8), (50, 8)]), ("Curl", [(12, 10)])]
        )
        _ = try repository.startWorkout(fromSaved: nil, at: day1.addingTimeInterval(2 * 86_400))
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.workouts.map(\.name), ["Quick Workout", "Legs"])
        XCTAssertEqual(viewModel.workouts.map(\.setCount), [3, 1])
        XCTAssertEqual(viewModel.workouts.map(\.exerciseNames), [["Row", "Curl"], ["Squat"]])
        XCTAssertEqual(viewModel.workouts.map(\.duration), [3600, 3600])
    }

    func testFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
