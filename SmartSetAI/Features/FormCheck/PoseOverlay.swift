import SwiftUI

/// Draws lines over the person in the camera picture.
struct PoseOverlay: View {
    let pose: BodyPose
    /// True for the front camera, whose picture is shown like a mirror.
    let isMirrored: Bool

    var body: some View {
        Canvas { context, size in
            let place = { (joint: BodyJoint) in
                pose[joint].map {
                    Self.point($0, aspectRatio: pose.aspectRatio, in: size, isMirrored: isMirrored)
                }
            }
            var lines = Path()
            for (start, end) in BodyJoint.bones {
                guard let start = place(start), let end = place(end) else { continue }
                lines.move(to: start)
                lines.addLine(to: end)
            }
            context.stroke(
                lines, with: .color(.accent), style: StrokeStyle(lineWidth: 5, lineCap: .round)
            )
            for joint in BodyJoint.allCases {
                guard let center = place(joint) else { continue }
                let dot = CGRect(x: center.x - 5, y: center.y - 5, width: 10, height: 10)
                context.fill(Path(ellipseIn: dot), with: .color(.white))
            }
        }
        .accessibilityHidden(true)
    }

    /// Where a joint is on screen, when the whole picture is fitted and centered in `size`.
    static func point(
        _ joint: JointPosition, aspectRatio: Double, in size: CGSize, isMirrored: Bool
    ) -> CGPoint {
        let height = min(size.height, size.width / aspectRatio)
        let x = isMirrored ? aspectRatio - joint.x : joint.x
        return CGPoint(
            x: size.width / 2 + (x - aspectRatio / 2) * height,
            y: size.height / 2 + (0.5 - joint.y) * height
        )
    }
}
