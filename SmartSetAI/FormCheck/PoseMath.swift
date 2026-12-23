import Foundation

nonisolated enum PoseMath {
    /// The angle at `vertex` in degrees, from 0 to 180. Nil if two points are in the same place.
    static func angle(
        _ first: JointPosition, at vertex: JointPosition, _ second: JointPosition
    ) -> Double? {
        let a = (x: first.x - vertex.x, y: first.y - vertex.y)
        let b = (x: second.x - vertex.x, y: second.y - vertex.y)
        let lengths = hypot(a.x, a.y) * hypot(b.x, b.y)
        guard lengths > 0 else { return nil }
        return degrees(acos(clamp((a.x * b.x + a.y * b.y) / lengths)))
    }

    /// How far a thigh or shin is from level, in degrees: 90 is upright, 0 is level, and below 0
    /// means its top end is lower than its bottom end. From the front, a bone tipping toward the
    /// camera only looks shorter, so its angle has to come from its height.
    /// - Parameters:
    ///   - height: How far the top joint is above the bottom one now.
    ///   - length: The same distance when standing upright.
    static func tilt(height: Double, length: Double) -> Double? {
        guard length > 0 else { return nil }
        return degrees(asin(clamp(height / length)))
    }

    /// The height of the hips above the knees, averaged over both legs.
    static func thighHeight(_ pose: BodyPose) -> Double? {
        averageHeight(of: (.leftHip, .rightHip), above: (.leftKnee, .rightKnee), in: pose)
    }

    /// The height of the knees above the ankles, averaged over both legs.
    static func shinHeight(_ pose: BodyPose) -> Double? {
        averageHeight(of: (.leftKnee, .rightKnee), above: (.leftAnkle, .rightAnkle), in: pose)
    }

    /// The distance between the knees divided by the distance between the ankles. Gets smaller
    /// as the knees cave in.
    static func kneeSpread(_ pose: BodyPose) -> Double? {
        guard let leftKnee = pose[.leftKnee], let rightKnee = pose[.rightKnee],
              let leftAnkle = pose[.leftAnkle], let rightAnkle = pose[.rightAnkle]
        else { return nil }
        let ankles = abs(leftAnkle.x - rightAnkle.x)
        guard ankles > 0 else { return nil }
        return abs(leftKnee.x - rightKnee.x) / ankles
    }

    private static func averageHeight(
        of top: (BodyJoint, BodyJoint), above bottom: (BodyJoint, BodyJoint), in pose: BodyPose
    ) -> Double? {
        guard let top0 = pose[top.0], let top1 = pose[top.1],
              let bottom0 = pose[bottom.0], let bottom1 = pose[bottom.1]
        else { return nil }
        return (top0.y + top1.y - bottom0.y - bottom1.y) / 2
    }

    /// Rounding can push a value just past 1, which acos and asin can't handle.
    private static func clamp(_ value: Double) -> Double { min(1, max(-1, value)) }

    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}
