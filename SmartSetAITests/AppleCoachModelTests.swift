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

    func testRetriesInANewConversationOnlyForUnnamedErrors() {
        let full = GenerationError.exceededContextWindowSize(.init(debugDescription: "Test"))
        let unnamed = NSError(domain: "Unnamed", code: -1)
        XCTAssertTrue(AppleCoachModel.isWorthRetrying(unnamed, isContinuing: false))
        XCTAssertFalse(AppleCoachModel.isWorthRetrying(full, isContinuing: false))
        XCTAssertTrue(AppleCoachModel.isWorthRetrying(full, isContinuing: true))
        XCTAssertFalse(AppleCoachModel.isWorthRetrying(CancellationError(), isContinuing: true))
    }

    func testInstructionsMentionTheUsersUnit() {
        XCTAssertTrue(AppleCoachModel.instructions(unit: .kg).contains("Weights are in kg"))
    }
}
