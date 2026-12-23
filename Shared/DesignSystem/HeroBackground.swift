import SwiftUI

/// The fill of a screen's one main card. It's dark in light mode too, so content on it uses the
/// dark color scheme.
struct HeroBackground: View {
    var body: some View {
        Color.heroFill.overlay {
            PlateRings(
                center: UnitPoint(x: 0.96, y: 0.3), spacing: 32, color: .white.opacity(0.08)
            )
        }
    }
}
