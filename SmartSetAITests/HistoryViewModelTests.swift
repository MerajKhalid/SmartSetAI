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

    func testWorkoutsAreCountedByWeekAndGroupedByMonth() throws {
        let week: TimeInterval = 7 * 86_400
        // June 15, 2025. The others are the same week, a week before, and ten weeks before.
        for date in [day1, day1.addingTimeInterval(3600 * 2), day1 - week, day1 - 10 * week] {
            try repository.logWorkout(at: date, [("Row", [(50, 8)])])
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        let viewModel = HistoryViewModel(
            repository: repository, calendar: calendar, now: { [day1] in day1 }
        )
        viewModel.load()
        XCTAssertEqual(viewModel.weeks.map(\.count), [0, 0, 0, 0, 0, 0, 1, 2])
        XCTAssertEqual(viewModel.months.map(\.workouts.count), [3, 1])
    }

    func testFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
