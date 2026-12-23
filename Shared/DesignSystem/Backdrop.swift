import SwiftUI

/// The soft teal light behind a screen. It fades out before the bottom, where lists are read.
struct Backdrop: View {
    var body: some View {
        MeshGradient(
            width: 3, height: 4,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.18], [0.6, 0.14], [1, 0.22],
                [0, 0.5], [0.5, 0.45], [1, 0.55],
                [0, 1], [0.5, 1], [1, 1]
            ],
            colors: [
                .backdropDeep, .backdropGlow, .backdropGlow,
                .backdropDeep, .backdropGlow, .backdropDeep,
                .backdropBase, .backdropBase, .backdropBase,
                .backdropBase, .backdropBase, .backdropBase
            ]
        )
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
