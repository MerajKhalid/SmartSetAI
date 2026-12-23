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

    private func makeViewModel(now: Date, firstWeekday: Int = 1) throws -> HistoryViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = firstWeekday
        return HistoryViewModel(repository: repository, calendar: calendar, now: { now })
    }

    func testTheCalendarMarksTheDaysWithWorkouts() throws {
        // Sunday June 15, 2025, twice, and May 16.
        for date in [day1 + 3600, day1, day1 - 30 * 86_400] {
            try repository.logWorkout(at: date, [("Row", [(50, 8)])])
        }
        let viewModel = try makeViewModel(now: day1 + 86_400)
        viewModel.load()

        // Nothing before the first workout, or after today.
        XCTAssertEqual(viewModel.months.map(\.days.count), [30, 31])
        XCTAssertEqual(viewModel.months.map(\.workoutCount), [2, 1])
        let june = try XCTUnwrap(viewModel.months.first)
        XCTAssertEqual(june.days.filter { !$0.workouts.isEmpty }.map(\.number), [15])
        XCTAssertEqual(june.days[14].workouts.map(\.startedAt), [day1, day1 + 3600])
        XCTAssertEqual(june.days.filter(\.isToday).map(\.number), [16])
    }

    func testWeeksStartOnTheUsersFirstWeekday() throws {
        try repository.logWorkout(at: day1, [("Row", [(50, 8)])])
        // June 1, 2025 was a Sunday.
        let sunday = try makeViewModel(now: day1)
        sunday.load()
        XCTAssertEqual(sunday.weekdays.first, "Sun")
        XCTAssertEqual(sunday.months.first?.leadingBlanks, 0)
        let monday = try makeViewModel(now: day1, firstWeekday: 2)
        monday.load()
        XCTAssertEqual(monday.weekdays, ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        XCTAssertEqual(monday.months.first?.leadingBlanks, 6)
        // June 1 is alone in the first row, and June 30 in the last.
        XCTAssertEqual(monday.months.first?.weeks.map(\.days.count), [1, 7, 7, 7, 7, 1])
    }

    func testChoosingAYearShowsItsMonths() throws {
        // June 2023 and June 2025.
        let old = day1 - 731 * 86_400
        for date in [day1, old] { try repository.logWorkout(at: date, [("Row", [(50, 8)])]) }
        let viewModel = try makeViewModel(now: day1)
        viewModel.load()
        XCTAssertEqual(viewModel.years, [2025, 2023])
        XCTAssertEqual(viewModel.year, 2025)
        XCTAssertEqual(viewModel.months.count, 6)

        viewModel.year = 2023
        XCTAssertEqual(viewModel.months.count, 7)
        XCTAssertEqual(viewModel.months.last?.workoutCount, 1)
        // Coming back from a workout loads again, and keeps the year.
        viewModel.load()
        XCTAssertEqual(viewModel.year, 2023)
    }

    func testFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
