import SwiftUI

/// Half of a tilted orbit, thin at both ends and thickest near the far one. It grows with `progress`.
/// The other half is the same shape turned upside down.
struct SwooshLine: Shape {
    var progress: CGFloat
    let thickness: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    private static let start = -100.0
    private static let end = 14.0
    private static let tilt = -10.0

    func path(in rect: CGRect) -> Path {
        guard progress > 0 else { return Path() }
        let steps = 80
        var outer: [CGPoint] = []
        var inner: [CGPoint] = []
        for step in 0...steps {
            let part = Double(step) / Double(steps) * progress
            let angle = Angle.degrees(Self.start + (Self.end - Self.start) * part).radians
            // Rises slowly and falls quickly, so the line looks like a stroke of a brush.
            let half = thickness / 2 * sin(.pi * pow(part, 2))
            outer.append(point(angle, grownBy: half, in: rect))
            inner.append(point(angle, grownBy: -half, in: rect))
        }
        var path = Path()
        path.addLines(outer + inner.reversed())
        path.closeSubpath()
        return path
    }

    private func point(_ angle: Double, grownBy extra: CGFloat, in rect: CGRect) -> CGPoint {
        let x = cos(angle) * (rect.width / 2 + extra)
        let y = sin(angle) * (rect.height / 2 + extra)
        let tilt = Angle.degrees(Self.tilt).radians
        return CGPoint(
            x: rect.midX + x * cos(tilt) - y * sin(tilt),
            y: rect.midY + x * sin(tilt) + y * cos(tilt)
        )
    }
}
