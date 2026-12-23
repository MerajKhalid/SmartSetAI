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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Backdrop())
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
        case .setup: FormSetupView(guide: request.guide) { viewModel.start() }
        case .starting: ProgressView("Starting the camera…")
        case .live, .interrupted: FormLiveView(viewModel: viewModel)
        case .finished:
            FormResultView(result: viewModel.result, setNumber: request.setNumber) {
                onUse(viewModel.result)
                dismiss()
            } onRetry: {
                viewModel.start()
            }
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
                .buttonStyle(.borderedProminent)
            }
        case .failed:
            ContentUnavailableView {
                Label("The camera stopped working", systemImage: "video.slash")
            } actions: {
                Button("Try Again") { viewModel.start() }.buttonStyle(.borderedProminent)
            }
        }
    }

    private func problem(_ title: String, _ text: String) -> some View {
        ContentUnavailableView(title, systemImage: "video.slash", description: Text(text))
    }
}
