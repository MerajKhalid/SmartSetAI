import XCTest
@testable import SmartSetAI

/// Runs every case with Apple's real model. Slow, and the replies vary, so it only runs from
/// `scripts/run-evals.sh`.
@MainActor
final class CoachEvalTests: XCTestCase {
    func testRunEvals() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard let output = environment["COACH_EVAL_OUTPUT"] else {
            throw XCTSkip("Run scripts/run-evals.sh to grade the coach.")
        }
        let folder = URL(filePath: output)
        let repeats = environment["COACH_EVAL_REPEATS"].flatMap { Int($0) } ?? 3

        var attempts: [EvalRun.Attempt] = []
        let only = environment["COACH_EVAL_ONLY"].map { $0.split(separator: ",") } ?? []
        let cases = try EvalCase.loadAll().filter { evalCase in
            only.isEmpty || only.contains { evalCase.id.hasPrefix($0) }
        }
        // One at a time, because the device only runs one reply at once anyway.
        for evalCase in cases {
            for _ in 0..<repeats { attempts.append(try await attempt(evalCase)) }
        }
        let run = EvalRun(
            date: .now, commit: environment["COACH_EVAL_COMMIT"] ?? "unknown",
            system: "iOS \(UIDevice.current.systemVersion) simulator, "
                + "macOS \(environment["COACH_EVAL_MACOS"] ?? "unknown")",
            note: environment["COACH_EVAL_NOTE"] ?? "", attempts: attempts
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let previous = try? decoder.decode(
            EvalRun.self, from: Data(contentsOf: folder.appending(path: "previous.json"))
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(run).write(to: folder.appending(path: "run.json"))
        try EvalReport(run: run, previous: previous).markdown().write(
            to: folder.appending(path: "run.md"), atomically: true, encoding: .utf8
        )
    }

    private func attempt(_ evalCase: EvalCase) async throws -> EvalRun.Attempt {
        let start = Date.now
        let repository = try evalCase.makeRepository(now: start)
        let toolbox = CoachToolbox(
            repository: repository, settings: { CoachSettings(unit: evalCase.unit) },
            recovery: { evalCase.recovery }, locale: Locale(identifier: "en_US")
        )
        var tools: [String] = []
        toolbox.onToolCall = { tools.append($0) }
        // The same screen logic and model as the app, so this grades what a user would see.
        let viewModel = CoachViewModel(
            toolbox: toolbox, model: CoachModelFactory.make(toolbox: toolbox)
        )
        guard viewModel.availability == .available else {
            // Stops the whole run, because a score without the AI would mean nothing.
            continueAfterFailure = false
            XCTFail("COACH_UNAVAILABLE: \(viewModel.availability)")
            throw CoachError.unavailable
        }
        var turns: [EvalOutcome.Turn] = []
        for message in evalCase.messages {
            viewModel.draft = message
            await viewModel.send()?.value
            let reply = try XCTUnwrap(viewModel.messages.last)
            turns.append(.init(message: message, reply: reply.text, cards: reply.cards))
        }
        let problems = EvalScorer(evalCase: evalCase)
            .problems(in: EvalOutcome(turns: turns, tools: tools))
        var attempt = EvalRun.Attempt(
            caseID: evalCase.id, category: evalCase.category, heldOut: evalCase.heldOut,
            passed: problems.isEmpty, seconds: Date.now.timeIntervalSince(start)
        )
        if !evalCase.heldOut {
            attempt.problems = problems
            attempt.tools = tools
            attempt.turns = turns.map {
                .init(message: $0.message, reply: $0.reply, cards: $0.cards.map(describe))
            }
        }
        return attempt
    }

    private func describe(_ card: CoachCard) -> String {
        switch card.content {
        case .recommendation(let exercise, let title, let reason):
            "\(exercise): \(title ?? "no weight"). \(reason)"
        case .recovery(let advice): advice
        case .set(let set):
            "Log \(set.exercise), \(WeightUnit.lb.format(kg: set.weightKg)) × \(set.reps)"
        case .plan(let plan):
            "\(plan.name): "
                + plan.after.map { "\($0.name) × \($0.setCount)" }.joined(separator: ", ")
        }
    }
}
