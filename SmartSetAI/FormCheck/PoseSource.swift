@preconcurrency import AVFoundation

nonisolated enum CameraSide: String, Codable, Sendable {
    case front, back
}

nonisolated enum PoseEvent: Equatable, Sendable {
    case pose(BodyPose)
    /// Something else, such as a phone call, is using the camera.
    case interrupted
    case resumed
    case failed
}

/// Where body positions come from. A protocol because the Simulator and tests have no camera.
nonisolated protocol PoseSource: AnyObject, Sendable {
    var isAvailable: Bool { get }
    /// What to show behind the drawn lines. Nil when there are no pictures.
    var session: AVCaptureSession? { get }
    /// Asks the user the first time only. False if they said no.
    func requestAccess() async -> Bool
    /// Starts watching. Replaces any earlier stream, and stops when the stream is dropped.
    func events(from side: CameraSide) -> AsyncStream<PoseEvent>
    func stop()
    /// Keeps the pictures being analyzed the same way up as those on screen.
    func setRotation(angle: Double)
}

enum PoseSourceFactory {
    /// The camera, or a made-up person doing squats when asked for.
    static func make() -> any PoseSource {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-poseScripted") {
            return ScriptedPoseSource()
        }
        #endif
        return CameraPoseSource()
    }
}

#if DEBUG
/// Someone who stands still for a second, then does a squat every 2 seconds.
nonisolated final class ScriptedPoseSource: PoseSource {
    let isAvailable = true
    var session: AVCaptureSession? { nil }
    func requestAccess() async -> Bool { true }
    func stop() {}
    func setRotation(angle: Double) {}

    func events(from side: CameraSide) -> AsyncStream<PoseEvent> {
        AsyncStream { continuation in
            let task = Task {
                var frame = 0
                while !Task.isCancelled {
                    let time = Double(frame) / 30
                    let depth = (1 - cos(max(0, time - 1) * .pi)) / 2
                    continuation.yield(.pose(Self.squat(depth: depth, time: time)))
                    frame += 1
                    try? await Task.sleep(for: .milliseconds(33))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// - Parameter depth: 0 is standing and 1 is thighs level.
    static func squat(depth: Double, time: Double) -> BodyPose {
        let drop = depth * 0.18
        var joints: [BodyJoint: JointPosition] = [:]
        func add(_ left: BodyJoint, _ right: BodyJoint, halfWidth: Double, y: Double) {
            joints[left] = JointPosition(x: 0.28 + halfWidth, y: y, confidence: 1)
            joints[right] = JointPosition(x: 0.28 - halfWidth, y: y, confidence: 1)
        }
        joints[.nose] = JointPosition(x: 0.28, y: 0.77 - drop, confidence: 1)
        joints[.neck] = JointPosition(x: 0.28, y: 0.68 - drop, confidence: 1)
        add(.leftShoulder, .rightShoulder, halfWidth: 0.08, y: 0.67 - drop)
        add(.leftElbow, .rightElbow, halfWidth: 0.12, y: 0.57 - drop)
        add(.leftWrist, .rightWrist, halfWidth: 0.09, y: 0.65 - drop)
        add(.leftHip, .rightHip, halfWidth: 0.05, y: 0.50 - drop)
        add(.leftKnee, .rightKnee, halfWidth: 0.07 + depth * 0.02, y: 0.32)
        add(.leftAnkle, .rightAnkle, halfWidth: 0.07, y: 0.14)
        return BodyPose(time: time, aspectRatio: 0.5625, joints: joints)
    }
}
#endif
