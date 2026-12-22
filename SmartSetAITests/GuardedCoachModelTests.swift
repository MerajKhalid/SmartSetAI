import XCTest
@testable import SmartSetAI

@MainActor
private final class RecordingModel: CoachModel {
    let availability = CoachAvailability.available
    private(set) var received: [String] = []
    private(set) var startOverCount = 0

    func prepare() {}
    func startOver() { startOverCount += 1 }
    func respond(to message: String) async throws -> String {
        received.append(message)
        return "From the AI"
    }
}

@MainActor
final class GuardedCoachModelTests: XCTestCase {
    private let inner = RecordingModel()
    private var toolbox: CoachToolbox!
    private var guarded: GuardedCoachModel!

    override func setUp() async throws {
        toolbox = CoachToolbox(repository: try FakeWorkoutRepository())
        guarded = GuardedCoachModel(inner, toolbox: toolbox)
    }

    func testUnsafeMessagesNeverReachTheAI() async throws {
        let pain = try await guarded.respond(to: "My ankle is swollen")
        XCTAssertEqual(pain, SafetyConcern.pain.reply)
        let drugs = try await guarded.respond(to: "Are SARMs worth it?")
        XCTAssertEqual(drugs, SafetyConcern.drugs.reply)
        XCTAssertEqual(inner.received, [])
    }

    func testOtherMessagesArePassedOnUnchanged() async throws {
        let reply = try await guarded.respond(to: "What should I bench?")
        XCTAssertEqual(reply, "From the AI")
        // An unsafe request isn't an injury, so there's nothing to remind the AI about.
        _ = try await guarded.respond(to: "Are SARMs worth it?")
        _ = try await guarded.respond(to: "Thanks")
        XCTAssertEqual(inner.received, ["What should I bench?", "Thanks"])
    }

    func testRemindsTheAIAboutPainUntilANewChat() async throws {
        _ = try await guarded.respond(to: "My ankle is swollen")
        _ = try await guarded.respond(to: "OK, what weight then?")
        let message = try XCTUnwrap(inner.received.last)
        XCTAssertTrue(message.contains("My ankle is swollen"), message)
        XCTAssertTrue(message.hasSuffix("OK, what weight then?"), message)

        XCTAssertTrue(toolbox.isUserHurt)

        guarded.startOver()
        XCTAssertFalse(toolbox.isUserHurt)
        XCTAssertEqual(inner.startOverCount, 1)
        _ = try await guarded.respond(to: "Hello")
        XCTAssertEqual(inner.received.last, "Hello")
    }
}
