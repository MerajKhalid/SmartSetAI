import XCTest
@testable import SmartSetAI

@MainActor
final class TodayViewModelTests: XCTestCase {
    private let repository = FakeWorkoutRepository()
    private let noon = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)
    private lazy var viewModel = TodayViewModel(repository: repository, now: { [noon] in noon })

    private func add(_ name: String, kg: Double, minutes: Double = 0) throws {
        try repository.addSet(
            exerciseName: name, weightKg: kg, reps: 5, lastRepDifficulty: nil,
            date: noon.addingTimeInterval(minutes * 60)
        )
    }

    func testStartsEmpty() {
        viewModel.load()
        XCTAssertTrue(viewModel.groups.isEmpty)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testGroupsByExerciseInOrderFirstDone() throws {
        try add("Squat", kg: 100)
        try add("Row", kg: 50, minutes: 1)
        try add("Squat", kg: 110, minutes: 2)
        viewModel.load()
        XCTAssertEqual(viewModel.groups.map(\.name), ["Squat", "Row"])
        XCTAssertEqual(viewModel.groups[0].rows.map(\.weightKg), [100, 110])
    }

    func testIgnoresOtherDays() throws {
        try add("Squat", kg: 100, minutes: -2 * 24 * 60)
        viewModel.load()
        XCTAssertTrue(viewModel.groups.isEmpty)
    }

    func testDeleteRemovesTheSet() throws {
        try add("Squat", kg: 100)
        try add("Squat", kg: 110, minutes: 1)
        viewModel.load()
        viewModel.deleteSet(id: viewModel.groups[0].rows[0].id)
        XCTAssertEqual(viewModel.groups[0].rows.map(\.weightKg), [110])
    }

    func testFailuresShowAMessageAndKeepTheList() throws {
        try add("Squat", kg: 100)
        viewModel.load()
        repository.shouldFail = true
        viewModel.deleteSet(id: viewModel.groups[0].rows[0].id)
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(viewModel.groups.count, 1)
    }
}
