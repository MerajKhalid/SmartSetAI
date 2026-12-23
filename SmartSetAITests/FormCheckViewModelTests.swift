import XCTest
@testable import SmartSetAI

@MainActor
final class FormCheckViewModelTests: XCTestCase {
    private let source = FakePoseSource()
    private lazy var viewModel = FormCheckViewModel(source: source)

    /// Standing still for a second, then squats of 2 seconds each.
    private func film(squats: Int, depth: Double = 1) -> [PoseEvent] {
        (0...(30 + squats * 60)).map { frame in
            let time = Double(frame) / 30
            let bend = depth * (1 - cos(max(0, time - 1) * .pi)) / 2
            return .pose(ScriptedPoseSource.squat(depth: bend, time: time))
        }
    }

    func testCountsASetAndShowsTheResult() async {
        XCTAssertEqual(viewModel.status, .setup)
        source.events = film(squats: 3, depth: 0.5)
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .live)
        XCTAssertEqual(viewModel.result, FormResult(reps: 3, shallowReps: 3))
        XCTAssertEqual(viewModel.hint, "Go deeper")
        viewModel.finish()
        XCTAssertEqual(viewModel.status, .finished)
        XCTAssertNil(viewModel.pose)
        XCTAssertEqual(viewModel.result.reps, 3)
    }

    func testTryingAgainStartsFromZero() async {
        source.events = film(squats: 2)
        await viewModel.start().value
        viewModel.finish()
        source.events = film(squats: 1)
        await viewModel.start().value
        XCTAssertEqual(viewModel.result, FormResult(reps: 1))
    }

    func testCameraProblems() async {
        source.allowsAccess = false
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .noAccess)
        source.isAvailable = false
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .noCamera)
        source.isAvailable = true
        source.allowsAccess = true
        source.events = [.failed]
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .failed)
    }

    func testInterruptionKeepsTheCount() async {
        source.events = film(squats: 2) + [.interrupted]
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .interrupted)
        XCTAssertEqual(viewModel.result.reps, 2)
        source.events = film(squats: 2) + [.interrupted, .resumed]
        await viewModel.start().value
        XCTAssertEqual(viewModel.status, .live)
        XCTAssertEqual(viewModel.result.reps, 2)
    }

    func testClosingBeforeTheCameraStartsCountsNothing() async {
        source.events = film(squats: 2)
        let task = viewModel.start()
        viewModel.close()
        await task.value
        XCTAssertNotEqual(viewModel.status, .live)
        XCTAssertEqual(viewModel.result.reps, 0)
    }

    func testHints() {
        var counter = SquatCounter()
        XCTAssertEqual(FormText.hint(for: counter, isInView: false), "Get your whole body in view")
        XCTAssertEqual(FormText.hint(for: counter, isInView: true), "Stand still for a moment")
        for case .pose(let pose) in film(squats: 0) { counter.add(pose) }
        XCTAssertEqual(FormText.hint(for: counter, isInView: true), "Ready, start your set")
    }

    func testWording() {
        XCTAssertEqual(FormText.summary(score: 100, shallowReps: 0, cavedReps: 0), "Form 100")
        XCTAssertEqual(
            FormText.summary(score: 81, shallowReps: 2, cavedReps: 1),
            "Form 81 · 2 shallow · 1 knees in"
        )
        XCTAssertTrue(FormText.advice(for: FormResult(reps: 5)).isEmpty)
        XCTAssertEqual(
            FormText.advice(for: FormResult(reps: 5, shallowReps: 1, cavedReps: 2)),
            [
                "1 rep too shallow. Try to get your thighs level.",
                "Knees moved in on 2 reps. Try to keep them over your toes.",
            ]
        )
    }

    func testOnlySupportedSquatsHaveAGuide() {
        for name in FormGuide.squats where name != "Squat" {
            XCTAssertEqual(ExerciseLibrary.bundled.exercise(named: name)?.name, name)
        }
        XCTAssertNotNil(FormGuide.guide(forExerciseNamed: "barbell squat"))
        for name in ["Split Squats", "Box Squat", "Smith Machine Squat", "Hack Squat", "Bench"] {
            XCTAssertNil(FormGuide.guide(forExerciseNamed: name), name)
        }
    }
}

@MainActor
final class UseFormResultTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private let result = FormResult(reps: 8, shallowReps: 2)

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
    }

    private func makeViewModel(_ exercise: String = "Squat") throws -> WorkoutViewModel {
        let id = try repository.startWorkout(fromSaved: nil, at: .now)
        let viewModel = WorkoutViewModel(
            repository: repository, workout: WorkoutLink(id: id), locale: Locale(identifier: "en_US")
        )
        viewModel.load(unit: .kg)
        viewModel.addExercise(named: exercise)
        return viewModel
    }

    func testFillsTheNextUnfinishedSetButNeverMarksItDone() throws {
        let viewModel = try makeViewModel()
        let first = try XCTUnwrap(viewModel.entries.first?.sets.first)
        viewModel.setWeight("60", forSet: first.id)
        viewModel.setReps("5", forSet: first.id)
        viewModel.toggleCompleted(set: first.id)
        viewModel.addSet(toEntry: viewModel.entries[0].id)

        let request = try XCTUnwrap(viewModel.formCheck(for: viewModel.entries[0]))
        XCTAssertEqual(request.setNumber, 2)
        viewModel.useFormResult(result, forSet: request.id)

        let sets = viewModel.entries[0].sets
        XCTAssertEqual(sets.map(\.repsText), ["5", "8"])
        XCTAssertEqual(sets.map(\.isCompleted), [true, false])
        XCTAssertEqual(sets.map(\.formText), [nil, "Form 88 · 2 shallow"])
        XCTAssertEqual(sets[1].weightText, "60")

        viewModel.toggleCompleted(set: request.id)
        XCTAssertNil(viewModel.formCheck(for: viewModel.entries[0]), "No sets left")
        let saved = try XCTUnwrap(repository.workouts().first?.sortedEntries.first?.sortedSets.last)
        XCTAssertEqual(saved.formScore, 88)
        XCTAssertEqual(SetRow(saved).formText, "Form 88 · 2 shallow")
        XCTAssertTrue(saved.isCompleted)
    }

    func testAnEmptyWeightStaysEmpty() throws {
        let viewModel = try makeViewModel()
        let id = try XCTUnwrap(viewModel.entries.first?.sets.first?.id)
        viewModel.useFormResult(result, forSet: id)
        XCTAssertEqual(viewModel.entries[0].sets[0].weightText, "")
        viewModel.toggleCompleted(set: id)
        XCTAssertFalse(viewModel.entries[0].sets[0].isCompleted)
    }

    func testFailedSaveChangesNothing() throws {
        let viewModel = try makeViewModel()
        let id = try XCTUnwrap(viewModel.entries.first?.sets.first?.id)
        repository.shouldFail = true
        viewModel.useFormResult(result, forSet: id)
        XCTAssertEqual(viewModel.errorMessage, "Fake failure")
        XCTAssertEqual(viewModel.entries[0].sets[0].repsText, "")
        XCTAssertNil(viewModel.entries[0].sets[0].formText)
    }

    func testNoRepsChangesNothing() throws {
        let viewModel = try makeViewModel()
        let id = try XCTUnwrap(viewModel.entries.first?.sets.first?.id)
        viewModel.useFormResult(FormResult(), forSet: id)
        XCTAssertNil(viewModel.entries[0].sets[0].formText)
    }

    func testNotOfferedForOtherExercisesOrFinishedWorkouts() throws {
        let bench = try makeViewModel("Bench")
        XCTAssertNil(bench.formCheck(for: bench.entries[0]))
        bench.addExercise(named: "Squat")
        XCTAssertNotNil(bench.formCheck(for: bench.entries[1]))
        let entry = bench.entries[1]
        XCTAssertTrue(bench.finish())
        bench.load(unit: .kg)
        XCTAssertNil(bench.formCheck(for: entry))
    }
}
