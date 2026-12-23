import AVFoundation
import XCTest
@testable import SmartSetAI

/// Sends exactly the events a test asks for, then ends.
nonisolated final class FakePoseSource: PoseSource, @unchecked Sendable {
    var isAvailable = true
    var allowsAccess = true
    var events: [PoseEvent] = []
    var session: AVCaptureSession? { nil }
    private(set) var continuation: AsyncStream<PoseEvent>.Continuation?

    func requestAccess() async -> Bool { allowsAccess }
    func stop() { continuation?.finish() }
    func setRotation(angle: Double) {}

    func events(from side: CameraSide) -> AsyncStream<PoseEvent> {
        let (stream, continuation) = AsyncStream<PoseEvent>.makeStream()
        self.continuation = continuation
        events.forEach { continuation.yield($0) }
        continuation.finish()
        return stream
    }
}

@MainActor
final class PoseRecorderViewModelTests: XCTestCase {
    private let source = FakePoseSource()
    private lazy var viewModel = PoseRecorderViewModel(source: source)

    private func pose(_ time: Double) -> BodyPose {
        ScriptedPoseSource.squat(depth: 0, time: time)
    }

    func testNoCameraAndNoAccess() async {
        source.allowsAccess = false
        await viewModel.run()
        XCTAssertEqual(viewModel.status, .noAccess)
        source.isAvailable = false
        await viewModel.run()
        XCTAssertEqual(viewModel.status, .noCamera)
        viewModel.toggleRecording()
        XCTAssertFalse(viewModel.isRecording)
    }

    func testRecordsOnlyWhileAsked() async {
        source.events = [.pose(pose(1))]
        await viewModel.run()
        XCTAssertEqual(viewModel.pose, pose(1))
        XCTAssertNil(viewModel.recording)

        viewModel.toggleRecording()
        source.events = [.pose(pose(2)), .pose(pose(3))]
        await viewModel.run()
        XCTAssertNil(viewModel.recording)
        viewModel.toggleRecording()
        viewModel.kind = .shallow
        viewModel.reps = 3
        XCTAssertEqual(
            viewModel.recording,
            PoseRecording(kind: .shallow, reps: 3, side: .front, poses: [pose(2), pose(3)])
        )
    }

    func testInterruptionStopsRecording() async {
        await viewModel.run()
        viewModel.toggleRecording()
        source.events = [.pose(pose(1)), .interrupted, .pose(pose(2))]
        await viewModel.run()
        XCTAssertEqual(viewModel.status, .interrupted)
        XCTAssertEqual(viewModel.recording?.poses, [pose(1)])
    }

    func testSwitchingCameraStartsAgain() async {
        await viewModel.run()
        viewModel.toggleRecording()
        viewModel.switchCamera()
        XCTAssertEqual(viewModel.side, .front, "Not while recording")
        viewModel.toggleRecording()
        viewModel.switchCamera()
        XCTAssertEqual(viewModel.side, .back)
    }
}

final class PoseOverlayTests: XCTestCase {
    func testPointsMatchTheFittedPicture() {
        // A 100 × 200 picture centered in a 200 × 200 space.
        let size = CGSize(width: 200, height: 200)
        let corner = JointPosition(x: 0, y: 0, confidence: 1)
        XCTAssertEqual(
            PoseOverlay.point(corner, aspectRatio: 0.5, in: size, isMirrored: false),
            CGPoint(x: 50, y: 200)
        )
        XCTAssertEqual(
            PoseOverlay.point(corner, aspectRatio: 0.5, in: size, isMirrored: true),
            CGPoint(x: 150, y: 200)
        )
        // A wide picture leaves space above and below instead.
        XCTAssertEqual(
            PoseOverlay.point(corner, aspectRatio: 2, in: size, isMirrored: false),
            CGPoint(x: 0, y: 150)
        )
    }

    func testTheBiggestPersonIsChosen() {
        let near = ScriptedPoseSource.squat(depth: 0, time: 0)
        var far = near
        far.joints = near.joints.mapValues {
            JointPosition(x: $0.x / 2, y: $0.y / 2, confidence: 1)
        }
        XCTAssertEqual(BodyPose.biggest(of: [far, near, far]), near)
        XCTAssertNil(BodyPose.biggest(of: []))
    }
}
