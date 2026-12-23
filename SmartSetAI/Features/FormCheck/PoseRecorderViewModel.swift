#if DEBUG
import AVFoundation
import Observation

/// Body positions from one set, with what really happened, for testing the rep counter.
nonisolated struct PoseRecording: Codable, Equatable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case good, shallow, kneesIn, smallDips, fast, walkingInAndOut
    }

    var kind: Kind
    /// How many reps were really done.
    var reps: Int
    var side: CameraSide
    var poses: [BodyPose]
}

@Observable
final class PoseRecorderViewModel {
    enum Status: Equatable {
        case starting, noCamera, noAccess, running, interrupted, failed
    }

    private(set) var status = Status.starting
    private(set) var pose: BodyPose?
    private(set) var isRecording = false
    private(set) var recorded: [BodyPose] = []
    private(set) var side = CameraSide.front
    var kind = PoseRecording.Kind.good
    var reps = 5

    @ObservationIgnored private let source: any PoseSource

    init(source: any PoseSource) {
        self.source = source
    }

    var session: AVCaptureSession? { source.session }

    /// Nil until something has been recorded.
    var recording: PoseRecording? {
        guard !isRecording, !recorded.isEmpty else { return nil }
        return PoseRecording(kind: kind, reps: reps, side: side, poses: recorded)
    }

    /// Runs until the camera stops or the task is cancelled.
    func run() async {
        guard source.isAvailable else {
            status = .noCamera
            return
        }
        guard await source.requestAccess() else {
            status = .noAccess
            return
        }
        guard !Task.isCancelled else { return }
        status = .running
        for await event in source.events(from: side) {
            switch event {
            case .pose(let pose):
                self.pose = pose
                if isRecording { recorded.append(pose) }
            case .interrupted:
                status = .interrupted
                isRecording = false
            case .resumed: status = .running
            case .failed:
                status = .failed
                isRecording = false
            }
        }
    }

    /// The screen then calls `run` again.
    func switchCamera() {
        guard !isRecording else { return }
        side = side == .front ? .back : .front
        recorded = []
        pose = nil
    }

    func toggleRecording() {
        if isRecording {
            isRecording = false
        } else if status == .running {
            recorded = []
            isRecording = true
        }
    }

    func setRotation(angle: Double) {
        source.setRotation(angle: angle)
    }
}
#endif
