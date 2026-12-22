import FoundationModels
import XCTest
@testable import SmartSetAI

@MainActor
final class AppleCoachModelTests: XCTestCase {
    private typealias GenerationError = LanguageModelSession.GenerationError

    func testOnlyRetriesWhenTheConversationMayBeFull() {
        let context = GenerationError.Context(debugDescription: "Test")
        XCTAssertTrue(AppleCoachModel.mayBeFull(GenerationError.exceededContextWindowSize(context)))
        XCTAssertTrue(AppleCoachModel.mayBeFull(NSError(domain: "Unnamed", code: -1)))
        XCTAssertFalse(AppleCoachModel.mayBeFull(GenerationError.guardrailViolation(context)))
        XCTAssertFalse(AppleCoachModel.mayBeFull(GenerationError.rateLimited(context)))
        XCTAssertFalse(AppleCoachModel.mayBeFull(CancellationError()))
    }

    func testInstructionsMentionTheUsersUnit() {
        XCTAssertTrue(AppleCoachModel.instructions(unit: .kg).contains("Weights are in kg"))
    }
}
