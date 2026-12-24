import SwiftUI

/// The camera picture with the rep count and a hint on top.
struct FormLiveView: View {
    let viewModel: FormCheckViewModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if viewModel.status == .interrupted {
                Text("Something else is using the camera. Your count is kept.")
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
            VStack(spacing: Theme.Space.l) {
                // Big, because it's read from a few meters away. Together at the top, so that they
                // don't cover the legs.
                HStack(spacing: Theme.Space.l) {
                    Text("\(viewModel.result.reps)")
                        .font(.system(size: 120, weight: .bold).width(.expanded).monospacedDigit())
                        .lineLimit(1)
                        .fixedSize()
                        .accessibilityLabel(FormText.reps(viewModel.result.reps))
                        .accessibilityIdentifier("repCount")
                    if viewModel.status == .live {
                        Text(viewModel.hint)
                            .font(.largeTitle.bold())
                            .minimumScaleFactor(0.6)
                            .padding(.vertical, Theme.Space.s)
                    }
                }
                .padding(.horizontal, Theme.Space.xl)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ink, in: .rect(cornerRadius: Theme.cardRadius))
                Spacer()
                Button("Stop", systemImage: "stop.fill") { viewModel.finish() }
                    .buttonStyle(.primaryOnHero)
            }
            .padding(Theme.Space.l)
        }
        .foregroundStyle(.white)
        // The picture is dark-framed in light mode too, so text and lines stay readable.
        .environment(\.colorScheme, .dark)
    }
}
