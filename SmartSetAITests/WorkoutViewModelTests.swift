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

    func testMarkingDoneSaysWhatIsMissing() throws {
        let viewModel = try makeViewModel()
        let id = try firstSet(viewModel).id
        XCTAssertEqual(viewModel.toggleCompleted(set: id), .weight(id))
        try fill(viewModel, weight: "60", reps: "")
        XCTAssertEqual(viewModel.toggleCompleted(set: id), .reps(id))
        try fill(viewModel, weight: "60", reps: "8")
        XCTAssertNil(viewModel.toggleCompleted(set: id))
        XCTAssertTrue(try firstSet(viewModel).isCompleted)
    }

    func testMarkingARecordDoneIsNoticedOnce() throws {
        try repository.logWorkout(at: start.addingTimeInterval(-86_400), [("Bench", [(60, 8)])])
        let viewModel = try makeViewModel()
        let id = try firstSet(viewModel).id
        try fill(viewModel, weight: "60", reps: "8")
        viewModel.toggleCompleted(set: id)
        XCTAssertEqual(viewModel.recordCount, 0)
        viewModel.toggleCompleted(set: id)
        try fill(viewModel, weight: "62.5", reps: "8")
        viewModel.toggleCompleted(set: id)
        XCTAssertEqual(viewModel.recordCount, 1)
        // Unmarking it isn't another record.
        viewModel.toggleCompleted(set: id)
        XCTAssertEqual(viewModel.recordCount, 1)
    }

    func testBodyWeightSquatOnlyAsksForReps() throws {
        let viewModel = try makeViewModel()
        viewModel.addExercise(named: "Bodyweight Squat")
        let id = viewModel.entries[1].sets[0].id
        XCTAssertTrue(viewModel.entries[1].usesBodyWeight)
        XCTAssertEqual(viewModel.toggleCompleted(set: id), .reps(id))
        viewModel.setReps("15", forSet: id)
        XCTAssertNil(viewModel.toggleCompleted(set: id))
        XCTAssertTrue(viewModel.entries[1].sets[0].isCompleted)
    }

    func testCountsDoneSetsAndFindsTheNext() throws {
        let viewModel = try makeViewModel()
        viewModel.addSet(toEntry: viewModel.entries[0].id)
        let sets = viewModel.entries[0].sets
        XCTAssertEqual(viewModel.nextSetID, sets[0].id)
        try fill(viewModel, weight: "60", reps: "8")
        viewModel.toggleCompleted(set: sets[0].id)
        XCTAssertEqual(viewModel.nextSetID, sets[1].id)
        XCTAssertEqual(viewModel.completedSetCount, 1)
        XCTAssertEqual(viewModel.setCount, 2)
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

    // MARK: Suggestions

    /// Starts a workout a week after doing the given bench sets.
    private func makeViewModel(after sets: [(kg: Double, reps: Int)]) throws -> WorkoutViewModel {
        try repository.logWorkout(at: start.addingTimeInterval(-7 * 86_400), [("Bench", sets)])
        let viewModel = try makeViewModel()
        viewModel.load(unit: .kg, repRange: .standard)
        return viewModel
    }

    private func texts(_ viewModel: WorkoutViewModel) -> [String] {
        viewModel.entries[0].sets.map { "\($0.weightText) × \($0.repsText)" }
    }

    private func title(_ viewModel: WorkoutViewModel) -> String? {
        viewModel.entries[0].recommendation?.title(unit: .kg, locale: Locale(identifier: "en_US"))
    }

    func testUsingASuggestionChangesTheWeightOfEveryUnfinishedSet() throws {
        let viewModel = try makeViewModel(after: [(40, 10), (60, 9), (60, 8), (60, 7)])
        XCTAssertEqual(title(viewModel), "Use 62.5 kg")
        viewModel.toggleCompleted(set: viewModel.entries[0].sets[1].id)
        XCTAssertEqual(title(viewModel), "Next set: use 62.5 kg")
        XCTAssertTrue(viewModel.canUseRecommendation(for: viewModel.entries[0]))

        // The finished set is left alone.
        viewModel.useRecommendation(forEntry: viewModel.entries[0].id)
        let expected = ["62.5 × 10", "60 × 9", "62.5 × 8", "62.5 × 7"]
        XCTAssertEqual(texts(viewModel), expected)
        XCTAssertFalse(viewModel.canUseRecommendation(for: viewModel.entries[0]))
        // It was saved, not just shown.
        viewModel.load(unit: .kg, repRange: .standard)
        XCTAssertEqual(texts(viewModel), expected)
    }

    func testUsingASuggestionAfterTheWeightWentUpDuringTheLastWorkout() throws {
        let viewModel = try makeViewModel(after: [(55, 9), (57.5, 9), (60, 9)])
        XCTAssertEqual(texts(viewModel), ["55 × 9", "57.5 × 9", "60 × 9"])
        viewModel.useRecommendation(forEntry: viewModel.entries[0].id)
        XCTAssertEqual(texts(viewModel), ["62.5 × 9", "62.5 × 9", "62.5 × 9"])
    }

    func testMarkingASetDoneOrNotUpdatesTheSuggestion() throws {
        let viewModel = try makeViewModel(after: [(60, 7), (60, 7)])
        XCTAssertEqual(title(viewModel), "Stay at 60 kg")
        XCTAssertFalse(viewModel.canUseRecommendation(for: viewModel.entries[0]))
        let first = viewModel.entries[0].sets[0].id
        viewModel.setReps("9", forSet: first)
        XCTAssertEqual(title(viewModel), "Stay at 60 kg")
        viewModel.toggleCompleted(set: first)
        XCTAssertEqual(title(viewModel), "Next set: use 62.5 kg")
        viewModel.toggleCompleted(set: first)
        XCTAssertEqual(title(viewModel), "Stay at 60 kg")

        // Nothing is left to suggest once every set is done.
        viewModel.toggleCompleted(set: first)
        viewModel.toggleCompleted(set: viewModel.entries[0].sets[1].id)
        XCTAssertNil(title(viewModel))
    }

    func testBlankSetsAreFilled() throws {
        let viewModel = try makeViewModel(after: [(60, 9)])
        try fill(viewModel, weight: "", reps: "")
        viewModel.useRecommendation(forEntry: viewModel.entries[0].id)
        XCTAssertEqual(texts(viewModel), ["62.5 × "])
        viewModel.load(unit: .kg, repRange: .standard)
        XCTAssertEqual(texts(viewModel), ["62.5 × "])
    }

    func testEachExerciseGetsItsKindOfSteps() throws {
        let lastWeek = start.addingTimeInterval(-7 * 86_400)
        let names = [
            "Dumbbell Bench Press", "My dumbbell move", "Shoulder Press",
            "Barbell Squat", "My squat", "Chest machine",
        ]
        try repository.logWorkout(at: lastWeek, names.map { ($0, [(11, 9)]) })
        let viewModel = try makeViewModel()
        names.forEach { viewModel.addExercise(named: $0) }
        viewModel.load(unit: .kg, repRange: .standard)
        XCTAssertEqual(
            viewModel.entries.dropFirst().map { $0.recommendation?.weightKg }, 
            [12.5, 12.5, 12.5, 16, 16, 13.5]
        )
    }

    func testSuggestionsFollowTheSettings() throws {
        let viewModel = try makeViewModel(after: [(60, 9)])
        viewModel.load(unit: .kg, repRange: RepRange(low: 8, high: 12))
        XCTAssertEqual(title(viewModel), "Stay at 60 kg")
        viewModel.load(unit: .kg, repRange: nil)
        XCTAssertNil(viewModel.entries[0].recommendation)
        XCTAssertFalse(viewModel.canUseRecommendation(for: viewModel.entries[0]))
    }

    func testFirstTimeSuggestionHasNothingToUse() throws {
        let viewModel = try makeViewModel()
        viewModel.addExercise(named: "Pushups")
        viewModel.load(unit: .kg, repRange: .standard)
        XCTAssertEqual(viewModel.entries[0].recommendation?.reason, .firstTime(.standard))
        XCTAssertFalse(viewModel.canUseRecommendation(for: viewModel.entries[0]))
        XCTAssertNil(viewModel.entries[1].recommendation)
    }

    func testFinishedWorkoutsShowNoSuggestions() throws {
        let viewModel = try makeViewModel(after: [(60, 9)])
        viewModel.toggleCompleted(set: try firstSet(viewModel).id)
        XCTAssertTrue(viewModel.finish())
        // Even with a set left to do, added to correct the past workout.
        viewModel.addSet(toEntry: viewModel.entries[0].id)
        XCTAssertNil(viewModel.entries[0].recommendation)
    }

    func testFailingToUseASuggestionChangesNothing() throws {
        let viewModel = try makeViewModel(after: [(60, 9)])
        repository.shouldFail = true
        viewModel.useRecommendation(forEntry: viewModel.entries[0].id)
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(texts(viewModel), ["60 × 9"])
    }

    // MARK: Swapping an exercise

    func testMissingEquipmentIsNotedUntilTheExerciseIsStarted() throws {
        let viewModel = try makeViewModel()
        let noBarbell = AvailableEquipment(missing: [.barbell])
        // "Bench" is made up, so nothing is known about its equipment.
        XCTAssertNil(viewModel.missingEquipment(for: viewModel.entries[0], available: noBarbell))
        viewModel.addExercise(named: "Barbell Squat")
        XCTAssertNil(viewModel.missingEquipment(for: viewModel.entries[1], available: .everything))
        XCTAssertEqual(
            viewModel.missingEquipment(for: viewModel.entries[1], available: noBarbell), .barbell
        )
        XCTAssertFalse(viewModel.isStarted(viewModel.entries[1]))

        let set = viewModel.entries[1].sets[0].id
        viewModel.setWeight("100", forSet: set)
        viewModel.setReps("5", forSet: set)
        viewModel.toggleCompleted(set: set)
        XCTAssertTrue(viewModel.isStarted(viewModel.entries[1]))
        XCTAssertNil(viewModel.missingEquipment(for: viewModel.entries[1], available: noBarbell))
    }

    func testSwappingAnExerciseOrShowingAnError() throws {
        let viewModel = try makeViewModel()
        viewModel.swapExercise(named: "Bench", with: "bench")
        XCTAssertNil(viewModel.errorMessage)
        viewModel.swapExercise(named: "Bench", with: "Dips")
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Dips"])
        XCTAssertNil(viewModel.errorMessage)

        repository.shouldFail = true
        viewModel.swapExercise(named: "Dips", with: "Bench")
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(viewModel.entries.map(\.exercise.name), ["Dips"])
    }
}
