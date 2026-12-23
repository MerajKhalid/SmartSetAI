#if DEBUG
import SwiftUI
import UniformTypeIdentifiers

/// A development tool for collecting test data. Not included in the App Store version.
struct PoseRecorderView: View {
    @State private var viewModel = PoseRecorderViewModel(source: PoseSourceFactory.make())

    var body: some View {
        VStack(spacing: 12) {
            camera
            controls.padding(.horizontal)
        }
        .padding(.bottom)
        .navigationTitle("Record Positions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Switch Camera", systemImage: "arrow.triangle.2.circlepath.camera") {
                viewModel.switchCamera()
            }
            .disabled(viewModel.isRecording)
        }
        .task(id: viewModel.side) { await viewModel.run() }
        // The phone isn't touched during a set, so it would otherwise lock.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var camera: some View {
        ZStack {
            Color.black
            if let session = viewModel.session, viewModel.status == .running {
                CameraPreview(session: session, side: viewModel.side) {
                    viewModel.setRotation(angle: $0)
                }
            }
            if let pose = viewModel.pose, viewModel.status == .running {
                PoseOverlay(pose: pose, isMirrored: viewModel.side == .front)
            }
            if let message {
                Text(message).foregroundStyle(.white).multilineTextAlignment(.center).padding()
            }
        }
    }

    private var message: String? {
        switch viewModel.status {
        case .running: nil
        case .starting: "Starting the camera…"
        case .noCamera: "This device has no camera."
        case .noAccess: "Allow camera access in the Settings app, under SmartSetAI."
        case .interrupted: "Something else is using the camera."
        case .failed: "The camera stopped working. Go back and try again."
        }
    }

    @ViewBuilder
    private var controls: some View {
        Button(viewModel.isRecording ? "Stop" : "Record") { viewModel.toggleRecording() }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(viewModel.isRecording ? .red : .accentColor)
            .disabled(viewModel.status != .running)
        if let recording = viewModel.recording {
            Picker("Kind of set", selection: $viewModel.kind) {
                ForEach(PoseRecording.Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Stepper("Reps really done: \(viewModel.reps)", value: $viewModel.reps, in: 0...30)
            ShareLink(
                "Export Body Positions", item: recording,
                preview: SharePreview("Body positions, no pictures")
            )
        } else {
            Text("Saves joint positions only, never pictures.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

extension PoseRecording: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { try JSONEncoder().encode($0) }
            .suggestedFileName { "squat-\($0.kind.rawValue)-\($0.reps).json" }
    }
}
#endif
