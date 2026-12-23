import XCTest
@testable import SmartSetAI

final class PoseMathTests: XCTestCase {
    private func point(_ x: Double, _ y: Double, confidence: Double = 1) -> JointPosition {
        JointPosition(x: x, y: y, confidence: confidence)
    }

    private func legs(hipY: Double, kneeHalfWidth: Double = 0.1) -> BodyPose {
        BodyPose(time: 0, aspectRatio: 0.5, joints: [
            .leftHip: point(0.3, hipY), .rightHip: point(0.2, hipY),
            .leftKnee: point(0.25 + kneeHalfWidth, 0.3),
            .rightKnee: point(0.25 - kneeHalfWidth, 0.3),
            .leftAnkle: point(0.35, 0.1), .rightAnkle: point(0.15, 0.1),
        ])
    }

    func testTilt() throws {
        for (height, expected) in [(0.2, 90.0), (0.1, 30), (0, 0), (-0.1, -30)] {
            let tilt = try XCTUnwrap(PoseMath.tilt(height: height, length: 0.2))
            XCTAssertEqual(tilt, expected, accuracy: 0.0001)
        }
        // Standing a little taller than when measured isn't an error.
        XCTAssertEqual(PoseMath.tilt(height: 0.21, length: 0.2), 90)
        XCTAssertNil(PoseMath.tilt(height: 0.1, length: 0))
    }

    func testHeights() throws {
        var pose = legs(hipY: 0.5)
        XCTAssertEqual(try XCTUnwrap(PoseMath.thighHeight(pose)), 0.2, accuracy: 0.0001)
        XCTAssertNil(PoseMath.torsoHeight(pose))
        pose.joints[.neck] = point(0.25, 0.75)
        XCTAssertEqual(try XCTUnwrap(PoseMath.torsoHeight(pose)), 0.25, accuracy: 0.0001)
    }

    func testKneesIn() {
        // Hips are 0.1 apart and ankles 0.2.
        XCTAssertEqual(PoseMath.kneesAreIn(legs(hipY: 0.3, kneeHalfWidth: 0.1)), false)
        XCTAssertEqual(PoseMath.kneesAreIn(legs(hipY: 0.3, kneeHalfWidth: 0.04)), true)

        var narrowStance = legs(hipY: 0.3, kneeHalfWidth: 0.04)
        narrowStance.joints[.leftAnkle]?.x = 0.29
        narrowStance.joints[.rightAnkle]?.x = 0.21
        XCTAssertEqual(PoseMath.kneesAreIn(narrowStance), false)

        var feetCutOff = legs(hipY: 0.3, kneeHalfWidth: 0.04)
        feetCutOff.joints[.leftAnkle] = nil
        XCTAssertEqual(PoseMath.kneesAreIn(feetCutOff), true)
    }

    func testMissingAndUncertainJointsAreNotMeasured() {
        var pose = legs(hipY: 0.5)
        pose.joints[.leftKnee]?.confidence = 0.1
        XCTAssertNil(pose[.leftKnee])
        XCTAssertNil(PoseMath.thighHeight(pose))
        XCTAssertNil(PoseMath.kneesAreIn(pose))
    }

    func testPosesCanBeSavedAndReadBack() throws {
        let pose = legs(hipY: 0.5)
        let data = try JSONEncoder().encode(pose)
        XCTAssertEqual(try JSONDecoder().decode(BodyPose.self, from: data), pose)
        // Readable names rather than a list of alternating names and positions.
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"leftHip\":{"))
    }
}
