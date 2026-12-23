import SwiftUI

/// One flat color behind a whole screen, with a weight plate barely pressed into it.
struct Backdrop: View {
    var body: some View {
        Color.backdropBase
            .overlay {
                PlateRings(
                    center: UnitPoint(x: 1, y: 0.75), spacing: 64, color: .accent.opacity(0.1)
                )
            }
            .ignoresSafeArea()
    }
}
