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

    func testFailureShowsAMessage() throws {
        let viewModel = try makeViewModel()
        repository.shouldFail = true
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
