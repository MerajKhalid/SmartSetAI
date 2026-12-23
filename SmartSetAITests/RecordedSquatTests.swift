import XCTest
@testable import SmartSetAI

/// Checks the counter against real sets. The files hold joint positions, not pictures.
final class RecordedSquatTests: XCTestCase {
    private func check(_ name: String) throws -> FormResult {
        let url = try XCTUnwrap(
            Bundle(for: Self.self).url(forResource: name, withExtension: "json")
        )
        let recording = try JSONDecoder().decode(PoseRecording.self, from: Data(contentsOf: url))
        var counter = SquatCounter()
        recording.poses.forEach { counter.add($0) }
        print("RECORDED \(name) \(counter.result)")
        return counter.result
    }

    func testGoodReps() throws {
        XCTAssertEqual(try check("squat-good-5"), FormResult(reps: 5))
    }

    func testShallowReps() throws {
        XCTAssertEqual(try check("squat-shallow-5"), FormResult(reps: 5, shallowReps: 5))
    }

    func testKneesIn() throws {
        let result = try check("squat-kneesIn-5")
        XCTAssertEqual(result.reps, 5)
        XCTAssertEqual(result.cavedReps, 5)
    }

    func testSmallDips() throws {
        XCTAssertEqual(try check("squat-smallDips-0").reps, 0)
    }

    /// The file says 0 reps because the number wasn't entered, but 8 squats can be seen in it.
    func testFastReps() throws {
        let result = try check("squat-fast-0")
        XCTAssertEqual(result.reps, 8)
        XCTAssertEqual(result.cavedReps, 0)
    }

    func testWalkingInAndOut() throws {
        let result = try check("squat-walkingInAndOut-3")
        XCTAssertEqual(result.reps, 3)
        XCTAssertEqual(result.cavedReps, 0)
    }
}
