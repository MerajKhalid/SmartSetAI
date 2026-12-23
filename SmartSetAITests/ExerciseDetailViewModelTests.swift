import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class ExerciseDetailViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let noon = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)
    private var lastWeek: Date { Calendar.current.date(byAdding: .day, value: -7, to: noon)! }

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
        try repository.logWorkout(at: lastWeek, [("Squat", [(90, 10)])])
        try repository.logWorkout(
            at: noon, [("Squat", [(100, 5), (110, 3)]), ("Row", [(500, 5)])]
        )
    }

    private func makeViewModel() throws -> ExerciseDetailViewModel {
        let squat = try XCTUnwrap(repository.exercises().first { $0.name == "Squat" })
        return ExerciseDetailViewModel(
            repository: repository,
            exercise: ExerciseLink(id: squat.persistentModelID, name: squat.name)
        )
    }

    func testChartTotalsPerDay() throws {
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.stats.map(\.heaviestKg), [90, 110])
        XCTAssertEqual(viewModel.stats.map(\.volumeKg), [900, 830])
    }

    func testSetsNotDoneYetAreLeftOut() throws {
        let saved = try repository.createSaved("B", [("Squat", 3)])
        _ = try repository.startWorkout(fromSaved: saved, at: noon.addingTimeInterval(7200))
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.stats.map(\.volumeKg), [900, 830])
    }

    func testListIsNewestDayFirst() throws {
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.days.map { $0.rows.map(\.weightKg) }, [[100, 110], [90]])
    }

    func testChartsUseTheUnitOnScreen() throws {
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.best(in: .kg).map(\.amount), [90, 110])
        XCTAssertEqual(try XCTUnwrap(viewModel.best(in: .lb).last).amount, 242.5, accuracy: 0.1)
        XCTAssertEqual(viewModel.totals(in: .kg).bars.map(\.amount), [900, 830])
        XCTAssertEqual(viewModel.totals(in: .kg).period, .day)
    }

    func testBodyWeightExercisesCountReps() throws {
        try repository.logWorkout(
            at: noon.addingTimeInterval(7200), [("Pushups", [(0, 12), (0, 9)])]
        )
        let pushups = try XCTUnwrap(repository.exercises().first { $0.name == "Pushups" })
        let viewModel = ExerciseDetailViewModel(
            repository: repository,
            exercise: ExerciseLink(id: pushups.persistentModelID, name: pushups.name)
        )
        viewModel.load()
        XCTAssertFalse(viewModel.usesWeight)
        XCTAssertEqual(viewModel.best(in: .lb).map(\.amount), [12])
        XCTAssertEqual(viewModel.totals(in: .lb).bars.map(\.amount), [21])
    }

    func testRangeHidesOlderDays() throws {
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.ranges, [.all], "A week of history leaves nothing to choose")
        try repository.logWorkout(
            at: Calendar.current.date(byAdding: .month, value: -5, to: noon)!, [("Squat", [(70, 5)])]
        )
        viewModel.load()
        XCTAssertEqual(viewModel.ranges, [.threeMonths, .all])
        XCTAssertEqual(viewModel.best(in: .kg).map(\.amount), [70, 90, 110])
        viewModel.range = .threeMonths
        XCTAssertEqual(viewModel.best(in: .kg).map(\.amount), [90, 110])
    }

    func testLongHistoryIsAddedUpByWeekOrMonth() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        func day(_ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day))!
        }
        XCTAssertEqual(BarPeriod(from: day(3, 1), to: day(3, 31), calendar: calendar), .day)
        XCTAssertEqual(BarPeriod(from: day(3, 1), to: day(5, 1), calendar: calendar), .week)
        XCTAssertEqual(BarPeriod(from: day(1, 1), to: day(9, 1), calendar: calendar), .month)
        let points = [day(3, 2), day(3, 20), day(4, 1)].map { ChartPoint(date: $0, amount: 10) }
        XCTAssertEqual(
            BarPeriod.month.totals(points, calendar: calendar),
            [ChartPoint(date: day(3, 1), amount: 20), ChartPoint(date: day(4, 1), amount: 10)]
        )
    }

    func testFailureShowsAMessage() throws {
        let viewModel = try makeViewModel()
        repository.shouldFail = true
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
