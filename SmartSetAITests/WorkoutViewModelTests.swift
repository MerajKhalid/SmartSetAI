import XCTest
@testable import SmartSetAI

@MainActor
final class WorkoutViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    /// Starts a workout containing one exercise with one blank set.
    private func makeViewModel(
        unit: WeightUnit = .kg, locale: String = "en_US"
    ) throws -> WorkoutViewModel {
        let id = try repository.startWorkout(fromSaved: nil, at: start)
        let viewModel = WorkoutViewModel(
            repository: repository, workout: WorkoutLink(id: id),
            locale: Locale(identifier: locale), now: { [start] in start.addingTimeInterval(2700) }
        )
        viewModel.load(unit: unit)
        viewModel.addExercise(named: "Bench")
        return viewModel
    }

    private func firstSet(_ viewModel: WorkoutViewModel) throws -> SetDraft {
        try XCTUnwrap(viewModel.entries.first?.sets.first)
    }

    private func fill(_ viewModel: WorkoutViewModel, weight: String, reps: String) throws {
        let id = try firstSet(viewModel).id
        viewModel.setWeight(weight, forSet: id)
        viewModel.setReps(reps, forSet: id)
    }

    private func savedSet() throws -> ExerciseSet {
        try XCTUnwrap(repository.workouts().first?.sortedEntries.first?.sortedSets.first)
    }

    func testNewExerciseStartsWithABlankSet() throws {
        let set = try firstSet(makeViewModel())
        XCTAssertEqual(set.weightText, "")
        XCTAssertEqual(set.repsText, "")
        XCTAssertFalse(set.isCompleted)
    }

    func testOnlyValidSetsCanBeCompleted() throws {
        let viewModel = try makeViewModel()
        let id = try firstSet(viewModel).id
        let cases: [(weight: String, reps: String, isValid: Bool)] = [
            ("100", "5", true), ("0", "5", true), ("62.5", "1", true),
            ("", "5", false), ("-1", "5", false), ("12abc", "5", false),
            ("100", "", false), ("100", "0", false), ("100", "2.5", false),
        ]
        for test in cases {
            try fill(viewModel, weight: test.weight, reps: test.reps)
            viewModel.toggleCompleted(set: id)
            XCTAssertEqual(
                try firstSet(viewModel).isCompleted, test.isValid, "\(test.weight) × \(test.reps)"
            )
            if test.isValid { viewModel.toggleCompleted(set: id) }
        }
    }

    func testCompletingSavesTheSet() throws {
        let viewModel = try makeViewModel(unit: .lb)
        try fill(viewModel, weight: "100", reps: "8")
        let id = try firstSet(viewModel).id
        viewModel.toggleCompleted(set: id)
        let saved = try savedSet()
        XCTAssertEqual(saved.weightKg, 45.359237, accuracy: 0.0001)
        XCTAssertEqual(saved.reps, 8)
        XCTAssertTrue(saved.isCompleted)
    }

    func testRetypingACompletedSetKeepsTheLastGoodValue() throws {
        let viewModel = try makeViewModel()
        try fill(viewModel, weight: "100", reps: "8")
        let id = try firstSet(viewModel).id
        viewModel.toggleCompleted(set: id)
        viewModel.setWeight("", forSet: id)
        XCTAssertEqual(try savedSet().weightKg, 100)
        viewModel.setWeight("105", forSet: id)
        XCTAssertEqual(try savedSet().weightKg, 105)
    }

    func testCompletingInAnotherUnitDoesNotChangeTheWeight() throws {
        let viewModel = try makeViewModel(unit: .lb)
        try fill(viewModel, weight: "100", reps: "8")
        let before = try savedSet().weightKg
        viewModel.load(unit: .kg)
        XCTAssertEqual(try firstSet(viewModel).weightText, "45.36")
        viewModel.toggleCompleted(set: try firstSet(viewModel).id)
        XCTAssertEqual(try savedSet().weightKg, before)
    }

    func testCommaDecimalsWorkWhereTheyAreUsed() throws {
        let viewModel = try makeViewModel(locale: "de_DE")
        try fill(viewModel, weight: "62,5", reps: "5")
        XCTAssertEqual(try savedSet().weightKg, 62.5)
    }

    func testMultipleSetsCopyTheOneAbove() throws {
        let viewModel = try makeViewModel()
        try fill(viewModel, weight: "100", reps: "8")
        viewModel.addSet(toEntry: viewModel.entries[0].id)
        viewModel.addSet(toEntry: viewModel.entries[0].id)
        XCTAssertEqual(viewModel.entries[0].sets.map(\.weightText), ["100", "100", "100"])
        viewModel.deleteSet(id: viewModel.entries[0].sets[1].id)
        XCTAssertEqual(viewModel.entries[0].sets.count, 2)
    }

    func testAddAndRemoveExercises() throws {
        let viewModel = try makeViewModel()
        viewModel.addExercise(named: "Dips")
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Bench", "Dips"])
        viewModel.removeEntry(id: viewModel.entries[0].id)
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Dips"])
        XCTAssertEqual(viewModel.exerciseNames, ["Bench", "Dips"])
    }

    func testLastTimeStaysVisibleAfterChangingTheWeight() throws {
        try repository.logWorkout(
            at: start.addingTimeInterval(-7 * 86_400), [("Bench", [(60, 8)])]
        )
        let viewModel = try makeViewModel()
        XCTAssertEqual(try firstSet(viewModel).weightText, "60")
        viewModel.setWeight("65", forSet: try firstSet(viewModel).id)
        viewModel.load(unit: .kg)
        XCTAssertEqual(viewModel.entries[0].lastTime.map(\.weightKg), [60])
        XCTAssertEqual(try firstSet(viewModel).weightText, "65")
    }

    func testFinishingLogsHowLongItTook() throws {
        let viewModel = try makeViewModel()
        XCTAssertTrue(viewModel.isActive)
        XCTAssertEqual(viewModel.unfinishedSetCount, 1)
        XCTAssertTrue(viewModel.finish())
        XCTAssertFalse(viewModel.isActive)
        XCTAssertEqual(viewModel.summary?.duration, 2700)
        XCTAssertEqual(viewModel.unfinishedSetCount, 0)
    }

    func testDurationText() {
        XCTAssertEqual(WorkoutSummary.format(duration: 30), "Under 1 min")
        XCTAssertTrue(WorkoutSummary.format(duration: 2759).contains("45"))
        let long = WorkoutSummary.format(duration: 3900)
        XCTAssertTrue(long.contains("1") && long.contains("5"), long)
    }

    func testDeletingClosesTheScreen() throws {
        let viewModel = try makeViewModel()
        viewModel.deleteWorkout()
        XCTAssertTrue(viewModel.isGone)
        XCTAssertTrue(try repository.workouts().isEmpty)
    }

    func testFailedEditShowsAMessageAndIsUndone() throws {
        let viewModel = try makeViewModel()
        try fill(viewModel, weight: "100", reps: "8")
        repository.shouldFail = true
        viewModel.toggleCompleted(set: try firstSet(viewModel).id)
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertFalse(try firstSet(viewModel).isCompleted)
        XCTAssertFalse(viewModel.finish())
    }

    func testBodyWeightExercisesOnlyNeedReps() throws {
        let viewModel = try makeViewModel()
        viewModel.addExercise(named: "Pushups")
        let set = viewModel.entries[1].sets[0]
        XCTAssertEqual(set.weightText, "0")
        XCTAssertEqual(set.repsText, "")
        viewModel.toggleCompleted(set: set.id)
        XCTAssertFalse(viewModel.entries[1].sets[0].isCompleted)
        viewModel.setReps("12", forSet: set.id)
        viewModel.toggleCompleted(set: set.id)
        XCTAssertTrue(viewModel.entries[1].sets[0].isCompleted)
        // Extra weight can still be added.
        viewModel.setWeight("10", forSet: set.id)
        XCTAssertEqual(viewModel.entries[1].sets[0].weightKg, 10)
    }

    // MARK: Swapping an exercise

    func testSwapIsOfferedOnlyWhenNeededAndNotStarted() throws {
        let viewModel = try makeViewModel()
        let noBarbell = AvailableEquipment(missing: [.barbell])
        // "Bench" is made up, so nothing is known about its equipment.
        XCTAssertNil(viewModel.swapSuggestion(for: viewModel.entries[0], available: noBarbell))

        viewModel.addExercise(named: "Barbell Squat")
        viewModel.addExercise(named: "Dumbbell Squat")
        XCTAssertNil(viewModel.swapSuggestion(for: viewModel.entries[1], available: .everything))
        let suggestion = try XCTUnwrap(
            viewModel.swapSuggestion(for: viewModel.entries[1], available: noBarbell)
        )
        XCTAssertEqual(suggestion.missing, .barbell)
        XCTAssertFalse(suggestion.options.isEmpty)
        XCTAssertFalse(suggestion.options.contains("Dumbbell Squat"))

        let set = viewModel.entries[1].sets[0].id
        viewModel.setWeight("100", forSet: set)
        viewModel.setReps("5", forSet: set)
        viewModel.toggleCompleted(set: set)
        XCTAssertNil(viewModel.swapSuggestion(for: viewModel.entries[1], available: noBarbell))
    }

    func testSwapReplacesTheExerciseOrShowsAnError() throws {
        let viewModel = try makeViewModel()
        viewModel.swapExercise(inEntry: viewModel.entries[0].id, with: "Dips")
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Dips"])
        XCTAssertNil(viewModel.errorMessage)

        repository.shouldFail = true
        viewModel.swapExercise(inEntry: viewModel.entries[0].id, with: "Bench")
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Dips"])
    }
}
