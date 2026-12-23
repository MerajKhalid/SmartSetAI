import AVFoundation
import SwiftUI

/// Shows the live camera picture, all of it, so that nothing the app sees is cut off.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    let side: CameraSide
    let onRotate: (Double) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspect
        view.onRotate = onRotate
        view.watchRotation(side: side)
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        view.onRotate = onRotate
        view.watchRotation(side: side)
    }

    final class PreviewView: UIView {
        override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        var onRotate: (Double) -> Void = { _ in }

        private var side: CameraSide?
        private var coordinator: AVCaptureDevice.RotationCoordinator?
        private var observation: NSKeyValueObservation?

        func watchRotation(side: CameraSide) {
            guard side != self.side, let device = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video, position: side == .front ? .front : .back
            ) else { return }
            self.side = side
            let coordinator = AVCaptureDevice.RotationCoordinator(
                device: device, previewLayer: previewLayer
            )
            self.coordinator = coordinator
            observation = coordinator.observe(
                \.videoRotationAngleForHorizonLevelPreview, options: .initial
            ) { [weak self] _, _ in
                Task { @MainActor [weak self] in self?.applyRotation() }
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            // The layer only has a connection once the camera is set up, which may be after the
            // first angle arrives.
            applyRotation()
        }

        private func applyRotation() {
            guard let angle = coordinator?.videoRotationAngleForHorizonLevelPreview else { return }
            if let connection = previewLayer.connection,
               connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
            onRotate(angle)
        }
    }
}
