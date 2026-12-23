import SwiftUI

/// The name of the app, with Beebo looking over it. Based on "SmartSetAI Robot Logo Splash.png".
struct SplashLogo: View {
    var showsName = true
    /// 0 is hidden behind the name, 1 is looking over it.
    var rise: CGFloat = 1
    var isHappy = true
    /// How much of the line around the name is drawn.
    var line: CGFloat = 1
    let width: CGFloat

    /// Everything below is measured on a logo 340 wide, then scaled.
    private static let size = CGSize(width: 340, height: 190)
    private var scale: CGFloat { width / Self.size.width }
    private static let edge: CGFloat = 86
    private static let blue = Color(red: 0x4C / 255, green: 0xC9 / 255, blue: 0xDE / 255)

    var body: some View {
        ZStack {
            swoosh
            swoosh.rotationEffect(.degrees(180), anchor: UnitPoint(x: 0.5, y: 109 / Self.size.height))
            beebo(.head)
                .offset(y: (1 - rise) * 80 * scale)
                // Cut off at the top of the letters, so he comes up from behind them.
                .mask(alignment: .top) { Rectangle().frame(height: (Self.edge + 4) * scale) }
            name
                .position(x: width / 2, y: 109 * scale)
                .opacity(showsName ? 1 : 0)
            beebo(.hands)
                .scaleEffect(min(1, rise * 2), anchor: UnitPoint(x: 0.5, y: Self.edge / Self.size.height))
                .opacity(min(1, rise * 4))
            sparks
        }
        .frame(width: width, height: Self.size.height * scale)
    }

    private var name: some View {
        // The app's own wide letters. It's a picture, so it doesn't follow the text size.
        Text("SmartSet\(Text("AI").foregroundStyle(Self.blue))")
            .font(.system(size: 45 * scale, weight: .bold).width(.expanded))
            .tracking(-0.6 * scale)
            .foregroundStyle(.white)
            .fixedSize()
    }

    private var swoosh: some View {
        SwooshLine(progress: line, thickness: 7 * scale)
            .fill(Self.blue)
            .frame(width: 330 * scale, height: 84 * scale)
            .position(x: width / 2, y: 109 * scale)
    }

    private func beebo(_ parts: BeeboFigure.Parts) -> some View {
        var pose = BeeboPose.peeking
        pose.squint = isHappy ? 1 : 0
        pose.headTilt = isHappy ? -6 : 0
        let size = 0.72 * scale
        return BeeboFigure(pose: pose, parts: parts)
            .frame(width: BeeboFigure.size.width * size, height: BeeboFigure.size.height * size)
            // His chin, 116 down in the drawing, rests on the edge.
            .position(x: width / 2, y: Self.edge * scale + (120 - 116) * size)
    }

    private var sparks: some View {
        Path { path in
            path.move(to: CGPoint(x: 217, y: 25))
            path.addLine(to: CGPoint(x: 221, y: 14))
            path.move(to: CGPoint(x: 224, y: 32))
            path.addLine(to: CGPoint(x: 233, y: 25))
        }
        .applying(CGAffineTransform(scaleX: scale, y: scale))
        .stroke(Self.blue, style: StrokeStyle(lineWidth: 4 * scale, lineCap: .round))
        .opacity(isHappy ? 1 : 0)
    }
}
