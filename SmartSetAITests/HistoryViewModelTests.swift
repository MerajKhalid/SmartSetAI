import XCTest
@testable import SmartSetAI

@MainActor
final class HistoryViewModelTests: XCTestCase {
    private let repository = FakeWorkoutRepository()
    private let today = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)
    private lazy var lastWeek = Calendar.current.date(byAdding: .day, value: -7, to: today)!

    private func add(_ name: String, at date: Date) throws {
        try repository.addSet(
            exerciseName: name, weightKg: 100, reps: 5, lastRepDifficulty: nil, date: date
        )
    }

    func testSessionsAreSummarizedNewestFirst() throws {
        try add("Squat", at: lastWeek)
        try add("Row", at: today)
        try add("Squat", at: today.addingTimeInterval(60))
        try add("Row", at: today.addingTimeInterval(120))
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.sessions.map(\.setCount), [3, 1])
        XCTAssertEqual(viewModel.sessions.map(\.exerciseNames), [["Row", "Squat"], ["Squat"]])
    }

    func testHistoryFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = HistoryViewModel(repository: repository)
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }

    func testSessionDetailShowsOnlyThatDay() throws {
        try add("Squat", at: lastWeek)
        try add("Row", at: today)
        let viewModel = SessionDetailViewModel(repository: repository, date: lastWeek)
        viewModel.load()
        XCTAssertEqual(viewModel.groups.map(\.name), ["Squat"])
    }

    func testSessionDetailFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = SessionDetailViewModel(repository: repository, date: today)
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
