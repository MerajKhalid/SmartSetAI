import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class ExerciseDetailViewModelTests: XCTestCase {
    private let repository = FakeWorkoutRepository()
    private let today = Calendar.current.startOfDay(for: .now).addingTimeInterval(12 * 3600)
    private lazy var lastWeek = Calendar.current.date(byAdding: .day, value: -7, to: today)!

    private func add(_ name: String = "Squat", kg: Double, reps: Int, at date: Date) throws {
        try repository.addSet(
            exerciseName: name, weightKg: kg, reps: reps, lastRepDifficulty: nil, date: date
        )
    }

    private func makeViewModel() throws -> ExerciseDetailViewModel {
        let squat = try repository.findOrCreateExercise(named: "Squat")
        return ExerciseDetailViewModel(
            repository: repository,
            exercise: ExerciseLink(id: squat.persistentModelID, name: squat.name)
        )
    }

    func testChartTotalsPerDay() throws {
        try add(kg: 100, reps: 5, at: today)
        try add(kg: 110, reps: 3, at: today.addingTimeInterval(60))
        try add(kg: 90, reps: 10, at: lastWeek)
        try add("Row", kg: 500, reps: 5, at: today)
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.stats.map(\.heaviestKg), [90, 110])
        XCTAssertEqual(viewModel.stats.map(\.volumeKg), [900, 830])
    }

    func testListIsNewestDayFirst() throws {
        try add(kg: 90, reps: 10, at: lastWeek)
        try add(kg: 100, reps: 5, at: today)
        let viewModel = try makeViewModel()
        viewModel.load()
        XCTAssertEqual(viewModel.days.map { $0.rows.map(\.weightKg) }, [[100], [90]])
    }

    func testFailureShowsAMessage() throws {
        let viewModel = try makeViewModel()
        repository.shouldFail = true
        viewModel.load()
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
