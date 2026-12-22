import XCTest
@testable import SmartSetAI

@MainActor
final class AddSetViewModelTests: XCTestCase {
    private let repository = FakeWorkoutRepository()

    private func makeViewModel(
        unit: WeightUnit = .kg, locale: String = "en_US"
    ) -> AddSetViewModel {
        let viewModel = AddSetViewModel(
            repository: repository, unit: unit, locale: Locale(identifier: locale)
        )
        viewModel.exerciseName = "Squat"
        viewModel.weightText = "100"
        viewModel.repsText = "5"
        return viewModel
    }

    func testBlankNameCannotBeSaved() {
        let viewModel = makeViewModel()
        viewModel.exerciseName = "  "
        XCTAssertFalse(viewModel.canSave)
        XCTAssertFalse(viewModel.save())
        XCTAssertTrue(repository.storedSets.isEmpty)
    }

    func testWeightValidation() {
        let viewModel = makeViewModel()
        for (text, isValid) in [("0", true), ("62.5", true), ("", false), ("-1", false), ("abc", false), ("12abc", false)] {
            viewModel.weightText = text
            XCTAssertEqual(viewModel.canSave, isValid, "weight '\(text)'")
        }
    }

    func testRepsValidation() {
        let viewModel = makeViewModel()
        for (text, isValid) in [("1", true), ("0", false), ("", false), ("-3", false), ("2.5", false)] {
            viewModel.repsText = text
            XCTAssertEqual(viewModel.canSave, isValid, "reps '\(text)'")
        }
    }

    func testDifficultyMustBeOneToTenOrSkipped() {
        let viewModel = makeViewModel()
        for (rating, isValid) in [(nil, true), (1, true), (10, true), (0, false), (11, false)] as [(Int?, Bool)] {
            viewModel.lastRepDifficulty = rating
            XCTAssertEqual(viewModel.canSave, isValid, "rating \(String(describing: rating))")
        }
    }

    func testSkippedRatingIsSavedAsNil() throws {
        XCTAssertTrue(makeViewModel().save())
        XCTAssertNil(try XCTUnwrap(repository.storedSets.first).lastRepDifficulty)
    }

    func testRatingIsSaved() {
        let viewModel = makeViewModel()
        viewModel.lastRepDifficulty = 9
        XCTAssertTrue(viewModel.save())
        XCTAssertEqual(repository.storedSets.first?.lastRepDifficulty, 9)
    }

    func testPoundsAreStoredAsKilograms() throws {
        XCTAssertTrue(makeViewModel(unit: .lb).save())
        let saved = try XCTUnwrap(repository.storedSets.first)
        XCTAssertEqual(saved.weightKg, 45.359237, accuracy: 0.0001)
    }

    func testCommaDecimalsWorkWhereTheyAreUsed() {
        let viewModel = makeViewModel(locale: "de_DE")
        viewModel.weightText = "62,5"
        XCTAssertTrue(viewModel.save())
        XCTAssertEqual(repository.storedSets.first?.weightKg, 62.5)
    }

    func testSuggestionsMatchTypedText() throws {
        for name in ["Bench Press", "Leg Press", "Squat"] {
            _ = try repository.findOrCreateExercise(named: name)
        }
        let viewModel = makeViewModel()
        viewModel.load()
        viewModel.exerciseName = ""
        XCTAssertEqual(viewModel.suggestions.count, 3)
        viewModel.exerciseName = "press"
        XCTAssertEqual(viewModel.suggestions, ["Bench Press", "Leg Press"])
        viewModel.exerciseName = "Squat"
        XCTAssertTrue(viewModel.suggestions.isEmpty)
    }

    func testSaveFailureShowsAMessage() {
        repository.shouldFail = true
        let viewModel = makeViewModel()
        XCTAssertFalse(viewModel.save())
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
    }
}
