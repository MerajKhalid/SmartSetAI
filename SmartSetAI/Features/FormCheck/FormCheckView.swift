import SwiftData
import SwiftUI

/// The set a form check is for.
struct FormCheckRequest: Identifiable {
    let id: PersistentIdentifier
    let exerciseName: String
    let setNumber: Int
    let guide: FormGuide
}

struct FormCheckView: View {
    let request: FormCheckRequest
    let onUse: (FormResult) -> Void
    @State private var viewModel = FormCheckViewModel(source: PoseSourceFactory.make())
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("\(request.exerciseName), set \(request.setNumber)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                    }
                    if viewModel.status == .live {
                        ToolbarItem(placement: .primaryAction) {
                            Button(
                                "Switch Camera",
                                systemImage: "arrow.triangle.2.circlepath.camera"
                            ) { viewModel.switchCamera() }
                        }
                    }
                }
        }
        // The phone isn't touched during a set, so it would otherwise lock.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            viewModel.close()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.status {
        case .setup: setup
        case .starting: ProgressView("Starting the camera…")
        case .live, .interrupted: live
        case .finished: finished
        case .noCamera:
            problem("No camera", "This device has no camera the form check can use.")
        case .noAccess:
            ContentUnavailableView {
                Label("Camera access is off", systemImage: "video.slash")
            } description: {
                Text("To check your form, allow SmartSetAI to use the camera.")
            } actions: {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        case .failed:
            ContentUnavailableView {
                Label("The camera stopped working", systemImage: "video.slash")
            } actions: {
                Button("Try Again") { viewModel.start() }
            }
        }
    }

    private func problem(_ title: String, _ text: String) -> some View {
        ContentUnavailableView(title, systemImage: "video.slash", description: Text(text))
    }

    private var setup: some View {
        List {
            Section("Set up your phone") {
                ForEach(Array(request.guide.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(index + 1).").foregroundStyle(.secondary)
                        Text(step)
                    }
                }
            }
            Section {
                Button("Start") { viewModel.start() }
                    .frame(maxWidth: .infinity)
                    .bold()
            } footer: {
                Text(
                    "No video is saved, and nothing leaves this iPhone. The form check is a rough "
                        + "guide and can make mistakes. Stop if something hurts."
                )
            }
        }
    }

    private var live: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if viewModel.status == .interrupted {
                Text("Something else is using the camera. Your count is kept.")
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding()
            } else {
                if let session = viewModel.session {
                    CameraPreview(session: session, side: viewModel.side) {
                        viewModel.setRotation(angle: $0)
                    }
                }
                if let pose = viewModel.pose {
                    PoseOverlay(pose: pose, isMirrored: viewModel.side == .front)
                }
            }
            VStack {
                // Big, because it's read from a few meters away.
                Text("\(viewModel.result.reps)")
                    .font(.system(size: 120, weight: .bold, design: .rounded))
                    .accessibilityLabel(FormText.reps(viewModel.result.reps))
                    .accessibilityIdentifier("repCount")
                Spacer()
                if viewModel.status == .live {
                    Text(viewModel.hint)
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                }
                Button("Stop") { viewModel.finish() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(.red)
            }
            .foregroundStyle(.white)
            .shadow(radius: 4)
            .padding()
        }
    }

    private var finished: some View {
        let result = viewModel.result
        return List {
            Section {
                LabeledContent("Reps", value: "\(result.reps)")
                if let score = result.score {
                    LabeledContent("Form score", value: "\(score) out of 100")
                }
            } footer: {
                if result.reps == 0 {
                    Text("No reps were seen. Check that your whole body is in view.")
                }
            }
            if result.reps > 0 {
                Section("Form") {
                    let advice = FormText.advice(for: result)
                    ForEach(advice, id: \.self) { Text($0) }
                    if advice.isEmpty { Text("No problems seen.") }
                }
            }
            Section {
                Button("Use for Set \(request.setNumber)") {
                    onUse(result)
                    dismiss()
                }
                .bold()
                .disabled(result.reps == 0)
                Button("Try Again") { viewModel.start() }
            } footer: {
                Text("This fills in the reps. Check them, then mark the set done yourself.")
            }
        }
    }
}
