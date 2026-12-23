import AVFoundation
import Observation

@Observable
final class FormCheckViewModel {
    enum Status: Equatable {
        case setup, starting, live, interrupted, finished
        case noCamera, noAccess, failed
    }

    private(set) var status = Status.setup
    private(set) var pose: BodyPose?
    private(set) var side = CameraSide.front
    private var counter = SquatCounter()

    @ObservationIgnored private let source: any PoseSource
    @ObservationIgnored private var watching: Task<Void, Never>?

    init(source: any PoseSource) {
        self.source = source
    }

    var session: AVCaptureSession? { source.session }
    var result: FormResult { counter.result }

    var hint: String {
        let isInView = pose.map { PoseMath.thighHeight($0) != nil && $0[.neck] != nil } ?? false
        return FormText.hint(for: counter, isInView: isInView)
    }

    /// Starts a new set from zero. The returned task finishes when the camera stops.
    @discardableResult
    func start() -> Task<Void, Never> {
        counter = SquatCounter()
        return watch()
    }

    /// Ends the set and shows how it went.
    func finish() {
        close()
        status = .finished
    }

    /// Turns the camera off.
    func close() {
        watching?.cancel()
        watching = nil
        source.stop()
        pose = nil
    }

    /// Keeps the count, in case it's pressed during a set.
    func switchCamera() {
        guard status == .live else { return }
        side = side == .front ? .back : .front
        watch()
    }

    func setRotation(angle: Double) {
        source.setRotation(angle: angle)
    }

    @discardableResult
    private func watch() -> Task<Void, Never> {
        watching?.cancel()
        pose = nil
        status = .starting
        let task = Task { await receive() }
        watching = task
        return task
    }

    private func receive() async {
        guard source.isAvailable else {
            status = .noCamera
            return
        }
        let isAllowed = await source.requestAccess()
        // The screen may have been closed while the question was showing.
        guard !Task.isCancelled else { return }
        guard isAllowed else {
            status = .noAccess
            return
        }
        status = .live
        for await event in source.events(from: side) {
            guard !Task.isCancelled else { return }
            switch event {
            case .pose(let pose):
                self.pose = pose
                counter.add(pose)
            case .interrupted:
                status = .interrupted
                pose = nil
            case .resumed: status = .live
            case .failed:
                status = .failed
                pose = nil
            }
        }
    }
}
