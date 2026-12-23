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

    func testAngles() throws {
        let vertex = point(0, 0)
        for (other, expected) in [
            (point(0, 2), 90.0), (point(-3, 0), 180), (point(1, 1), 45), (point(5, 0), 0),
        ] {
            let angle = try XCTUnwrap(PoseMath.angle(point(1, 0), at: vertex, other))
            XCTAssertEqual(angle, expected, accuracy: 0.0001)
        }
        XCTAssertNil(PoseMath.angle(vertex, at: vertex, point(1, 0)))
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

    func testLegMeasurements() throws {
        let pose = legs(hipY: 0.5)
        XCTAssertEqual(try XCTUnwrap(PoseMath.thighHeight(pose)), 0.2, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(PoseMath.shinHeight(pose)), 0.2, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(PoseMath.kneeSpread(pose)), 1, accuracy: 0.0001)
        let caved = legs(hipY: 0.3, kneeHalfWidth: 0.05)
        XCTAssertEqual(try XCTUnwrap(PoseMath.thighHeight(caved)), 0, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(PoseMath.kneeSpread(caved)), 0.5, accuracy: 0.0001)
    }

    func testMissingAndUncertainJointsAreNotMeasured() {
        var pose = legs(hipY: 0.5)
        pose.joints[.leftKnee]?.confidence = 0.1
        XCTAssertNil(pose[.leftKnee])
        XCTAssertNil(PoseMath.thighHeight(pose))
        XCTAssertNil(PoseMath.kneeSpread(pose))
        pose.joints[.leftHip] = nil
        XCTAssertNil(PoseMath.thighHeight(pose))
    }

    func testPosesCanBeSavedAndReadBack() throws {
        let pose = legs(hipY: 0.5)
        let data = try JSONEncoder().encode(pose)
        XCTAssertEqual(try JSONDecoder().decode(BodyPose.self, from: data), pose)
        // Readable names rather than a list of alternating names and positions.
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"leftHip\":{"))
    }
}
