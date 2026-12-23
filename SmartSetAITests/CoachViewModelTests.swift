import XCTest
@testable import SmartSetAI

@MainActor
private final class FakeCoachModel: CoachModel {
    var availability = CoachAvailability.available
    var onRespond: (String) async throws -> String = { _ in "Hi" }
    private(set) var startOverCount = 0

    func prepare() {}
    func startOver() { startOverCount += 1 }
    func respond(to message: String) async throws -> String { try await onRespond(message) }
}

@MainActor
final class CoachViewModelTests: XCTestCase {
    private var repository: FakeWorkoutRepository!
    private var toolbox: CoachToolbox!
    private var model: FakeCoachModel!
    private var viewModel: CoachViewModel!

    override func setUp() async throws {
        repository = try FakeWorkoutRepository()
        toolbox = CoachToolbox(repository: repository, settings: { CoachSettings(unit: .kg) })
        model = FakeCoachModel()
        viewModel = CoachViewModel(toolbox: toolbox, model: model)
    }

    private func send(_ text: String) async {
        viewModel.draft = text
        await viewModel.send()?.value
    }

    /// A reply that comes with a card for one set.
    private func sendSet() async throws -> CoachCard {
        model.onRespond = { [toolbox] _ in
            try toolbox!.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8)
        }
        await send("I did 8 at 100")
        return try XCTUnwrap(viewModel.messages.last?.cards.first)
    }

    private func loggedSetCount() throws -> Int {
        try repository.workouts().flatMap(\.sets).filter(\.isCompleted).count
    }

    func testSendingShowsTheQuestionThenTheReply() async {
        await send("  Hello ")
        XCTAssertEqual(viewModel.messages.map(\.text), ["Hello", "Hi"])
        XCTAssertEqual(viewModel.messages.map(\.sender), [.user, .coach])
        XCTAssertEqual(viewModel.draft, "")
        XCTAssertFalse(viewModel.isThinking)
    }

    func testCannotSendBlankTextOrWhileThinking() {
        viewModel.draft = "  "
        XCTAssertNil(viewModel.send())
        viewModel.draft = "One"
        XCTAssertNotNil(viewModel.send())
        XCTAssertTrue(viewModel.isThinking)
        viewModel.draft = "Two"
        XCTAssertNil(viewModel.send())
        XCTAssertEqual(viewModel.messages.count, 1)
    }

    func testErrorsAreShownAsAReply() async {
        model.onRespond = { _ in throw CoachError.declined }
        await send("Hello")
        XCTAssertEqual(viewModel.messages.last?.text, CoachError.declined.localizedDescription)
        XCTAssertFalse(viewModel.isThinking)
    }

    func testAsksForMissingRepsWhateverTheAISays() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        model.onRespond = { [toolbox] _ in
            _ = try? toolbox!.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8)
            return "Great, I logged it!"
        }
        await send("I just did leg press at 100")
        let question = try XCTUnwrap(viewModel.messages.last)
        XCTAssertTrue(question.text.hasPrefix("How many reps"), question.text)
        XCTAssertTrue(question.cards.isEmpty)

        // Answering it is enough to get the card.
        await send("8")
        XCTAssertEqual(viewModel.messages.last?.cards.count, 1)
        XCTAssertEqual(viewModel.messages.last?.text, CoachViewModel.confirmText)
    }

    func testAsksForMissingWeightOrAWorkout() async throws {
        model.onRespond = { [toolbox] _ in
            _ = try? toolbox!.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8)
            return "Great, I logged it!"
        }
        await send("I did 8 on leg press")
        XCTAssertEqual(viewModel.messages.last?.text.contains("Start a workout"), true)
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        await send("I did 8 on leg press")
        XCTAssertEqual(viewModel.messages.last?.text.hasPrefix("What weight"), true)
        // An old problem doesn't replace the next answer.
        model.onRespond = { _ in "You're welcome" }
        await send("Thanks")
        XCTAssertEqual(viewModel.messages.last?.text, "You're welcome")
    }

    func testTheAICannotClaimACardIsAlreadySaved() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        model.onRespond = { [toolbox] _ in
            _ = try toolbox!.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8)
            return "I logged your set!"
        }
        await send("I did 8 at 100")
        XCTAssertEqual(viewModel.messages.last?.text, CoachViewModel.confirmText)

        // Cards that only inform keep the AI's words.
        model.onRespond = { [toolbox] _ in
            _ = try toolbox!.progressionRecommendation(exercise: "Leg Press")
            return "Pick a light weight."
        }
        await send("What weight?")
        XCTAssertEqual(viewModel.messages.last?.text, "Pick a light weight.")
        XCTAssertEqual(viewModel.messages.last?.cards.count, 1)
    }

    func testTheAICannotSoftenTheWarningAboutABigJump() async throws {
        try repository.logWorkout(at: .now, [("Leg Press", [(60, 8)])])
        model.onRespond = { [toolbox] _ in
            _ = try? toolbox!.progressionRecommendation(exercise: "Leg Press")
            return "Sounds great, maybe a bit lighter!"
        }
        await send("I'm going to try 120 on leg press, sounds good?")
        let warning = try XCTUnwrap(viewModel.messages.last)
        XCTAssertTrue(warning.text.hasPrefix("That isn't safe. 120 kg is far more"), warning.text)
        XCTAssertTrue(warning.cards.isEmpty)
        // An ordinary question afterwards gets the AI's own answer.
        await send("Should I go up on leg press?")
        XCTAssertEqual(viewModel.messages.last?.text, "Sounds great, maybe a bit lighter!")
    }

    func testACardCanOnlyBeUsedOnce() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        let card = try await sendSet()
        viewModel.confirm(card)
        viewModel.confirm(card)
        viewModel.dismiss(card)
        XCTAssertEqual(try loggedSetCount(), 1)
        XCTAssertEqual(viewModel.messages.last?.cards.first?.state, .done)
    }

    func testADismissedCardCannotBeUsed() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        let card = try await sendSet()
        viewModel.dismiss(card)
        viewModel.confirm(card)
        XCTAssertEqual(try loggedSetCount(), 0)
        XCTAssertEqual(viewModel.messages.last?.cards.first?.state, .dismissed)
    }

    func testAFailedCardCanBeTriedAgain() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        let card = try await sendSet()
        repository.shouldFail = true
        viewModel.confirm(card)
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.messages.last?.cards.first?.state, .waiting)
        repository.shouldFail = false
        viewModel.confirm(card)
        XCTAssertEqual(try loggedSetCount(), 1)
    }

    func testNewChatIgnoresAReplyStillOnItsWay() async {
        let started = expectation(description: "started")
        model.onRespond = { _ in
            started.fulfill()
            try? await Task.sleep(for: .seconds(60)) // Ends early when cancelled.
            return "Late"
        }
        viewModel.draft = "Hello"
        let reply = viewModel.send()
        await fulfillment(of: [started], timeout: 5)
        viewModel.newChat()
        await reply?.value
        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertFalse(viewModel.isThinking)
        XCTAssertEqual(model.startOverCount, 1)
    }

    func testRepliesAreTypedOutBeforeTheNextMessage() async throws {
        viewModel.pace = ReplyPace(thinking: .milliseconds(50), longestTyping: .seconds(5))
        let reply = String(repeating: "word ", count: 10)
        model.onRespond = { _ in reply }
        viewModel.draft = "Hello"
        let task = viewModel.send()
        var typed: [Int] = []
        while viewModel.isThinking || viewModel.isTyping {
            if viewModel.isTyping {
                typed.append(try XCTUnwrap(viewModel.messages.last?.typedCount))
                viewModel.draft = "Too early"
                XCTAssertFalse(viewModel.canSend)
            }
            try await Task.sleep(for: .milliseconds(5))
        }
        await task?.value
        XCTAssertGreaterThan(Set(typed).count, 3)
        XCTAssertEqual(typed, typed.sorted())
        XCTAssertNil(viewModel.messages.last?.typedCount)
        XCTAssertEqual(viewModel.messages.last?.text, reply)
        XCTAssertTrue(viewModel.canSend)
    }

    func testNewChatStopsTheTyping() async throws {
        viewModel.pace = ReplyPace(thinking: .zero, longestTyping: .seconds(60))
        model.onRespond = { _ in String(repeating: "word ", count: 100) }
        viewModel.draft = "Hello"
        let task = viewModel.send()
        while !viewModel.isTyping { try await Task.sleep(for: .milliseconds(5)) }
        viewModel.newChat()
        await task?.value
        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertFalse(viewModel.isTyping)
    }

    func testBeebosMoodFollowsTheChat() async throws {
        _ = try repository.startWorkout(fromSaved: nil, at: .now)
        XCTAssertEqual(viewModel.mood, .hello)
        viewModel.pace = ReplyPace(thinking: .milliseconds(50), longestTyping: .seconds(5))
        model.onRespond = { [toolbox] _ in
            try toolbox!.proposeSet(exercise: "Leg Press", weight: 100, unit: .kg, reps: 8)
        }
        viewModel.draft = "I did 8 at 100"
        let task = viewModel.send()
        XCTAssertEqual(viewModel.mood, .thinking)
        while viewModel.isThinking { try await Task.sleep(for: .milliseconds(5)) }
        XCTAssertEqual(viewModel.mood, .talking)
        await task?.value
        XCTAssertEqual(viewModel.mood, .listening)
        viewModel.confirm(try XCTUnwrap(viewModel.messages.last?.cards.first))
        XCTAssertEqual(viewModel.mood, .proud)
        viewModel.newChat()
        XCTAssertEqual(viewModel.mood, .hello)
    }

    func testLongRepliesAreTypedFaster() {
        XCTAssertEqual(ReplyPace.natural.lettersPerStep(for: 50), 1)
        XCTAssertEqual(ReplyPace.natural.lettersPerStep(for: 200), 1)
        XCTAssertEqual(ReplyPace.natural.lettersPerStep(for: 201), 2)
        XCTAssertEqual(ReplyPace.natural.lettersPerStep(for: 1000), 5)
    }

    func testUnavailableShowsRulesInstead() throws {
        try repository.logWorkout(at: .now, [("Leg Press", [(100, 7)])])
        let reasons: [CoachAvailability] = [
            .deviceNotSupported, .turnedOff, .downloading, .languageNotSupported,
        ]
        for reason in reasons {
            model.availability = reason
            viewModel.load()
            XCTAssertEqual(viewModel.availability, reason)
            XCTAssertEqual(viewModel.suggestions.map(\.exercise), ["Leg Press"])
        }
        XCTAssertEqual(Set(reasons.map(\.explanation)).count, reasons.count)
        // Turned on in the Settings app since.
        model.availability = .available
        viewModel.load()
        XCTAssertEqual(viewModel.availability, .available)
    }
}
