import SwiftUI

/// Beebo, drawn in code so he can move and stays sharp at any size.
/// Based on "Cute Robot Weightlifter.png".
struct BeeboFigure: View, Animatable {
    var pose: BeeboPose
    /// How wide his mouth is open, from 0 to 1. Nil shows no mouth.
    var mouth: CGFloat?
    /// How many bubbles of thought to show, from 0 to 3.
    var bubbles = 0
    var parts = Parts.all

    /// The head and hands can be drawn apart, so he can look over something between the two.
    enum Parts { case all, head, hands }

    static let size = CGSize(width: 280, height: 240)

    // By hand, as @Animatable can't contain another type that uses it.
    var animatableData: BeeboPose.AnimatableData {
        get { pose.animatableData }
        set { pose.animatableData = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / Self.size.width, size.height / Self.size.height)
            context.translateBy(x: size.width / 2, y: (size.height - Self.size.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            switch parts {
            case .all:
                drawLegs(in: context)
                drawBody(in: context)
                drawHead(in: context)
                drawBarbell(in: context)
                drawArm(from: -42, elbow: pose.leftElbow, hand: pose.leftHand, in: context)
                drawArm(from: 42, elbow: pose.rightElbow, hand: pose.rightHand, in: context)
                drawBubbles(in: context)
            case .head:
                drawHead(in: context)
            case .hands:
                drawHand(at: pose.leftHand, in: context)
                drawHand(at: pose.rightHand, in: context)
            }
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
    }

    // MARK: - Colors, the same in light and dark mode

    private static let outline = Color(red: 0.06, green: 0.08, blue: 0.10)
    private static let shell = Color(red: 0.96, green: 0.96, blue: 0.95)
    private static let shade = Color(red: 0.75, green: 0.77, blue: 0.82)
    private static let metal = Color(red: 0.31, green: 0.32, blue: 0.37)
    private static let metalLight = Color(red: 0.45, green: 0.46, blue: 0.52)
    private static let screen = Color(red: 0.04, green: 0.06, blue: 0.09)
    private static let glow = Color(red: 0.49, green: 0.88, blue: 0.96)
    private static let line: CGFloat = 5

    // MARK: - Parts

    private func drawLegs(in context: GraphicsContext) {
        context.fill(
            Path(ellipseIn: CGRect(x: -72, y: 220, width: 144, height: 18)),
            with: .color(.black.opacity(0.18))
        )
        for side in [-1.0, 1.0] {
            limb([CGPoint(x: 20 * side, y: 176), CGPoint(x: 28 * side, y: 192)], width: 18, color: Self.metal, in: context)
            limb([CGPoint(x: 30 * side, y: 196), CGPoint(x: 33 * side, y: 210)], width: 24, color: Self.shell, in: context)
            let foot = Path(
                roundedRect: CGRect(x: 36 * side - 24, y: 204, width: 48, height: 24),
                cornerRadii: RectangleCornerRadii(topLeading: 16, bottomLeading: 7, bottomTrailing: 7, topTrailing: 16)
            )
            shaded(foot, in: context, shadeFrom: 220)
        }
    }

    private func drawBody(in context: GraphicsContext) {
        fill(Path(CGRect(x: -14, y: 108, width: 28, height: 20)), Self.metal, in: context)
        let torso = Path(
            roundedRect: CGRect(x: -42, y: 122, width: 84, height: 62),
            cornerRadii: RectangleCornerRadii(topLeading: 20, bottomLeading: 30, bottomTrailing: 30, topTrailing: 20)
        )
        shaded(torso, in: context, shadeFrom: 172)
        fill(Path(roundedRect: CGRect(x: -15, y: 138, width: 30, height: 10), cornerRadius: 5), Self.metal, in: context, line: 3)
    }

    private func drawHead(in context: GraphicsContext) {
        var context = context
        // Tilts around his neck.
        context.translateBy(x: 0, y: 114)
        context.rotate(by: .degrees(pose.headTilt))
        context.translateBy(x: 0, y: -114)
        for side in [-1.0, 1.0] {
            fill(
                Path(roundedRect: CGRect(x: 54 * side - 10, y: 62, width: 20, height: 36), cornerRadius: 9),
                Self.metal, in: context
            )
        }
        shaded(Path(roundedRect: CGRect(x: -54, y: 38, width: 108, height: 78), cornerRadius: 32), in: context, shadeFrom: 106)
        context.fill(
            Path(roundedRect: CGRect(x: -44, y: 48, width: 88, height: 54), cornerRadius: 21),
            with: .color(Self.screen)
        )
        for side in [-1.0, 1.0] { drawEye(side: side, in: context) }
        if let mouth {
            let height = 3 + 7 * mouth
            context.fill(
                Path(roundedRect: CGRect(x: -7, y: 91 - height / 2, width: 14, height: height), cornerRadius: min(height / 2, 5)),
                with: .color(Self.glow)
            )
        }
    }

    private func drawEye(side: Double, in context: GraphicsContext) {
        var open = context
        open.opacity = 1 - pose.squint
        let height = 4 + 18 * pose.eyeOpenness
        let middle = CGPoint(x: 21 * side + pose.gaze.x, y: 73 + pose.gaze.y)
        // Closed eyes are wider, so they look asleep rather than missing.
        let width = 11 + 7 * (1 - pose.eyeOpenness)
        open.fill(
            Path(
                roundedRect: CGRect(x: middle.x - width / 2, y: middle.y - height / 2, width: width, height: height),
                cornerRadius: min(width, height) / 2
            ),
            with: .color(Self.glow)
        )
        var shut = context
        shut.opacity = pose.squint
        var path = Path()
        path.move(to: CGPoint(x: 31 * side, y: 65))
        path.addLine(to: CGPoint(x: 16 * side, y: 74))
        path.addLine(to: CGPoint(x: 31 * side, y: 83))
        shut.stroke(path, with: .color(Self.glow), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
    }

    private func drawArm(
        from shoulder: Double, elbow: CGPoint, hand: CGPoint, in context: GraphicsContext
    ) {
        let start = CGPoint(x: shoulder, y: 138)
        limb([start, elbow, hand], width: 14, color: Self.metal, in: context)
        let wrist = CGPoint(x: elbow.x + (hand.x - elbow.x) * 0.7, y: elbow.y + (hand.y - elbow.y) * 0.7)
        let sleeve = CGPoint(x: elbow.x + (hand.x - elbow.x) * 0.2, y: elbow.y + (hand.y - elbow.y) * 0.2)
        limb([sleeve, wrist], width: 21, color: Self.shell, in: context)
        drawHand(at: hand, in: context)
    }

    private func drawHand(at hand: CGPoint, in context: GraphicsContext) {
        fill(Path(ellipseIn: CGRect(x: hand.x - 14, y: hand.y - 13, width: 28, height: 26)), Self.shell, in: context)
        // Two fingers.
        for offset in [-4.0, 4.0] {
            var finger = Path()
            finger.move(to: CGPoint(x: hand.x + offset, y: hand.y - 3))
            finger.addLine(to: CGPoint(x: hand.x + offset, y: hand.y + 5))
            context.stroke(finger, with: .color(Self.outline), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
    }

    /// It follows his hands, so he really lifts it when he changes pose.
    private func drawBarbell(in context: GraphicsContext) {
        guard pose.barbell > 0 else { return }
        var context = context
        context.opacity = pose.barbell
        let y = (pose.leftHand.y + pose.rightHand.y) / 2
        limb([CGPoint(x: -132, y: y), CGPoint(x: 132, y: y)], width: 7, color: Self.metalLight, in: context)
        for side in [-1.0, 1.0] {
            for (x, width, height) in [(121.0, 16.0, 44.0), (104.0, 18.0, 58.0)] {
                let plate = CGRect(x: x * side - width / 2, y: y - height / 2, width: width, height: height)
                fill(Path(roundedRect: plate, cornerRadius: 6), Self.metal, in: context)
                context.fill(
                    Path(roundedRect: CGRect(x: plate.minX + 4, y: plate.minY + 5, width: 3.5, height: height - 10), cornerRadius: 2),
                    with: .color(Self.metalLight)
                )
            }
        }
    }

    private func drawBubbles(in context: GraphicsContext) {
        let all = [(CGPoint(x: 72, y: 42), 5.0), (CGPoint(x: 88, y: 27), 7.5), (CGPoint(x: 111, y: 14), 11.0)]
        for (middle, radius) in all.prefix(bubbles) {
            fill(
                Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)),
                Self.shell, in: context, line: 3
            )
        }
    }

    // MARK: - Drawing with an outline

    private func fill(_ path: Path, _ color: Color, in context: GraphicsContext, line: CGFloat = line) {
        context.stroke(path, with: .color(Self.outline), style: StrokeStyle(lineWidth: line * 2, lineJoin: .round))
        context.fill(path, with: .color(color))
    }

    /// White, with a flat shadow along the bottom.
    private func shaded(_ path: Path, in context: GraphicsContext, shadeFrom y: CGFloat) {
        fill(path, Self.shell, in: context)
        var clipped = context
        clipped.clip(to: path)
        clipped.fill(Path(CGRect(x: -140, y: y, width: 280, height: 240)), with: .color(Self.shade))
    }

    private func limb(_ points: [CGPoint], width: CGFloat, color: Color, in context: GraphicsContext) {
        var path = Path()
        path.addLines(points)
        for (width, color) in [(width + Self.line * 2, Self.outline), (width, color)] {
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }
}
