import Foundation

nonisolated enum PoseMath {
    /// How far the thighs are from level, in degrees: 90 is upright, 0 is level, and below 0
    /// means the hips are lower than the knees. From the front, a thigh tipping toward the
    /// camera only looks shorter, so its angle has to come from its height.
    /// - Parameters:
    ///   - height: How far the hips are above the knees now.
    ///   - length: The same distance when standing upright.
    static func tilt(height: Double, length: Double) -> Double? {
        guard length > 0 else { return nil }
        return degrees(asin(clamp(height / length)))
    }

    /// The height of the hips above the knees, averaged over both legs.
    static func thighHeight(_ pose: BodyPose) -> Double? {
        guard let hips = height(of: (.leftHip, .rightHip), in: pose),
              let knees = height(of: (.leftKnee, .rightKnee), in: pose)
        else { return nil }
        return hips - knees
    }

    /// The height of the neck above the hips.
    static func torsoHeight(_ pose: BodyPose) -> Double? {
        guard let neck = pose[.neck], let hips = height(of: (.leftHip, .rightHip), in: pose)
        else { return nil }
        return neck.y - hips
    }

    /// True when the knees are closer together than both the hips and the ankles. Ankles are
    /// often cut off by the edge of the picture, and then only the hips are compared. Nil if the
    /// knees or hips can't be seen.
    static func kneesAreIn(_ pose: BodyPose) -> Bool? {
        guard let knees = width(of: (.leftKnee, .rightKnee), in: pose),
              let hips = width(of: (.leftHip, .rightHip), in: pose)
        else { return nil }
        // Someone who stands with their feet close together has narrow knees without caving in.
        let ankles = width(of: (.leftAnkle, .rightAnkle), in: pose) ?? .infinity
        return knees < hips && knees < ankles * 0.95
    }

    private static func height(of pair: (BodyJoint, BodyJoint), in pose: BodyPose) -> Double? {
        guard let left = pose[pair.0], let right = pose[pair.1] else { return nil }
        return (left.y + right.y) / 2
    }

    private static func width(of pair: (BodyJoint, BodyJoint), in pose: BodyPose) -> Double? {
        guard let left = pose[pair.0], let right = pose[pair.1] else { return nil }
        return abs(left.x - right.x)
    }

    /// Rounding can push a value just past 1, which asin can't handle.
    private static func clamp(_ value: Double) -> Double { min(1, max(-1, value)) }

    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}
