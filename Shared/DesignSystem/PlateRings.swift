import SwiftUI

/// The grooves of a weight plate, the app's one decoration.
struct PlateRings: View {
    let center: UnitPoint
    /// Points between one groove and the next.
    let spacing: CGFloat
    let color: Color

    var body: some View {
        Canvas { context, size in
            let middle = CGPoint(x: size.width * center.x, y: size.height * center.y)
            let reach = hypot(size.width, size.height)
            for (index, radius) in stride(from: spacing, through: reach, by: spacing).enumerated() {
                let ring = Path(ellipseIn: CGRect(
                    x: middle.x - radius, y: middle.y - radius,
                    width: radius * 2, height: radius * 2
                ))
                // The second is the plate's raised rim.
                context.stroke(ring, with: .color(color), lineWidth: index == 1 ? 8 : 1)
            }
        }
        .accessibilityHidden(true)
    }
}
