import AVFoundation
import Vision

/// Finds body positions in live camera pictures. Each picture is only held in memory while it's
/// analyzed, and is never saved.
///
/// Unchecked because the compiler can't see that every variable is only used on `queue`.
nonisolated final class CameraPoseSource: NSObject, PoseSource, @unchecked Sendable {
    private let captureSession = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "SmartSetAI.camera")

    private var continuation: AsyncStream<PoseEvent>.Continuation?
    /// Counts up with each stream, so that late results from an earlier one can be ignored.
    private var streamNumber = 0
    private var isAnalyzing = false
    private var rotationAngle = 90.0
    private var observers: [any NSObjectProtocol] = []

    override init() {
        super.init()
        let center = NotificationCenter.default
        for (name, event) in [
            (AVCaptureSession.wasInterruptedNotification, PoseEvent.interrupted),
            (AVCaptureSession.interruptionEndedNotification, .resumed),
            (AVCaptureSession.runtimeErrorNotification, .failed),
        ] {
            observers.append(
                center.addObserver(forName: name, object: captureSession, queue: nil) { [weak self] _ in
                    guard let self else { return }
                    queue.async { self.continuation?.yield(event) }
                }
            )
        }
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    var isAvailable: Bool { AVCaptureDevice.default(for: .video) != nil }
    var session: AVCaptureSession? { captureSession }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    func events(from side: CameraSide) -> AsyncStream<PoseEvent> {
        AsyncStream { continuation in
            queue.async { [self] in
                self.continuation?.finish()
                streamNumber += 1
                let number = streamNumber
                self.continuation = continuation
                continuation.onTermination = { [weak self] _ in
                    guard let self else { return }
                    queue.async { self.stop(streamNumber: number) }
                }
                if configure(side) {
                    captureSession.startRunning()
                } else {
                    continuation.yield(.failed)
                }
            }
        }
    }

    func stop() {
        queue.async { [self] in stop(streamNumber: streamNumber) }
    }

    func setRotation(angle: Double) {
        queue.async { [self] in
            rotationAngle = angle
            applyRotation()
        }
    }

    // MARK: - Only on `queue`

    private func stop(streamNumber number: Int) {
        guard number == streamNumber, let continuation else { return }
        self.continuation = nil
        continuation.finish()
        captureSession.stopRunning()
    }

    private func configure(_ side: CameraSide) -> Bool {
        captureSession.beginConfiguration()
        defer { captureSession.commitConfiguration() }
        captureSession.inputs.forEach(captureSession.removeInput)
        guard let device = AVCaptureDevice.default(
            .builtInWideAngleCamera, for: .video, position: side == .front ? .front : .back
        ), let input = try? AVCaptureDeviceInput(device: device), captureSession.canAddInput(input)
        else { return false }
        captureSession.addInput(input)
        if captureSession.canSetSessionPreset(.hd1280x720) {
            captureSession.sessionPreset = .hd1280x720
        }
        if captureSession.outputs.isEmpty {
            guard captureSession.canAddOutput(output) else { return false }
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: queue)
            captureSession.addOutput(output)
        }
        applyRotation()
        return true
    }

    private func applyRotation() {
        guard let connection = output.connection(with: .video) else { return }
        if connection.isVideoRotationAngleSupported(rotationAngle) {
            connection.videoRotationAngle = rotationAngle
        }
        // Never mirrored, so that the person's left stays their left. Only the screen is mirrored.
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }
    }
}

nonisolated extension CameraPoseSource: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        // Skips pictures while busy, so that the lines on screen never fall behind.
        guard !isAnalyzing, continuation != nil, let image = sampleBuffer.imageBuffer else { return }
        isAnalyzing = true
        let number = streamNumber
        let time = sampleBuffer.presentationTimeStamp.seconds
        let aspectRatio = Double(CVPixelBufferGetWidth(image)) / Double(CVPixelBufferGetHeight(image))
        nonisolated(unsafe) let picture = image
        Task {
            let bodies = (try? await DetectHumanBodyPoseRequest().perform(on: picture)) ?? []
            let pose = BodyPose.nearest(in: bodies, time: time, aspectRatio: aspectRatio)
            queue.async { [self] in
                isAnalyzing = false
                if number == streamNumber { continuation?.yield(.pose(pose)) }
            }
        }
    }
}

nonisolated extension BodyPose {
    private static let visionNames: [BodyJoint: HumanBodyPoseObservation.JointName] = [
        .nose: .nose, .neck: .neck,
        .leftShoulder: .leftShoulder, .rightShoulder: .rightShoulder,
        .leftElbow: .leftElbow, .rightElbow: .rightElbow,
        .leftWrist: .leftWrist, .rightWrist: .rightWrist,
        .leftHip: .leftHip, .rightHip: .rightHip,
        .leftKnee: .leftKnee, .rightKnee: .rightKnee,
        .leftAnkle: .leftAnkle, .rightAnkle: .rightAnkle,
    ]

    /// The person who looks biggest, so that others in the gym are ignored.
    fileprivate static func nearest(
        in bodies: [HumanBodyPoseObservation], time: Double, aspectRatio: Double
    ) -> BodyPose {
        let poses = bodies.map { body in
            BodyPose(time: time, aspectRatio: aspectRatio, joints: visionNames.compactMapValues {
                body.joint(for: $0).map {
                    JointPosition(
                        x: $0.location.x * aspectRatio, y: $0.location.y,
                        confidence: Double($0.confidence)
                    )
                }
            })
        }
        return biggest(of: poses) ?? BodyPose(time: time, aspectRatio: aspectRatio, joints: [:])
    }

    static func biggest(of poses: [BodyPose]) -> BodyPose? {
        poses.max { $0.size < $1.size }
    }

    /// The distance across all the joints that can be seen.
    private var size: Double {
        let seen = BodyJoint.allCases.compactMap { self[$0] }
        guard let left = seen.map(\.x).min(), let right = seen.map(\.x).max(),
              let bottom = seen.map(\.y).min(), let top = seen.map(\.y).max()
        else { return 0 }
        return hypot(right - left, top - bottom)
    }
}
