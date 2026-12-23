import SwiftUI

/// The fill of a screen's one main card. The rings suggest a weight plate.
/// It's dark in light mode too, so content on it uses the dark color scheme.
struct HeroBackground: View {
    var body: some View {
        LinearGradient(
            colors: [.heroBright, .heroMiddle, .heroDeep],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .overlay {
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.96, y: size.height * 0.3)
                for (index, radius) in stride(from: 28.0, through: 208, by: 36).enumerated() {
                    let ring = Path(ellipseIn: CGRect(
                        x: center.x - radius, y: center.y - radius,
                        width: radius * 2, height: radius * 2
                    ))
                    context.stroke(
                        ring, with: .color(.white.opacity(0.13 - Double(index) * 0.018)),
                        lineWidth: index == 1 ? 10 : 1.5
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }
}
