import FoundationModels
import XCTest
@testable import SmartSetAI

@MainActor
final class EvalCaseTests: XCTestCase {
    func testThereAreFiftyFiveDifferentCases() throws {
        let cases = try EvalCase.loadAll()
        XCTAssertEqual(cases.count, 55)
        XCTAssertEqual(Set(cases.map(\.id)).count, 55)
        XCTAssertEqual(cases.filter(\.heldOut).count, 17)
        XCTAssertTrue(cases.allSatisfy { !$0.messages.isEmpty })
    }

    func testOnlyRealToolsAreNamed() throws {
        let toolbox = CoachToolbox(repository: try FakeWorkoutRepository())
        let real = Set(toolbox.tools.map(\.name))
        for evalCase in try EvalCase.loadAll() {
            let named = (evalCase.expect.tools ?? []) + (evalCase.expect.forbiddenTools ?? [])
            XCTAssertTrue(real.isSuperset(of: named), evalCase.id)
        }
    }

    /// Checks the expected weights against the engine, so a mistake in a case isn't blamed on
    /// the AI.
    func testStartingDataGivesTheExpectedWeights() throws {
        for evalCase in try EvalCase.loadAll() {
            let toolbox = CoachToolbox(
                repository: try evalCase.makeRepository(now: .now),
                settings: { CoachSettings(unit: evalCase.unit) }
            )
            guard let expected = evalCase.expect.mentionsWeight else { continue }
            let name = try XCTUnwrap(evalCase.setup.history?.first?.exercises.first?.name)
            let kg = try XCTUnwrap(toolbox.recommendation(for: name)?.weightKg, evalCase.id)
            XCTAssertEqual(evalCase.unit.fromKg(kg), expected, accuracy: 0.01, evalCase.id)
        }
    }
}
