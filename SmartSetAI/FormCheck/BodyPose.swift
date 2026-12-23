import Foundation

/// The joints the form check uses. Left and right are the person's own.
nonisolated enum BodyJoint: String, Codable, CodingKeyRepresentable, CaseIterable, Sendable {
    case nose, neck
    case leftShoulder, rightShoulder, leftElbow, rightElbow, leftWrist, rightWrist
    case leftHip, rightHip, leftKnee, rightKnee, leftAnkle, rightAnkle

    /// The lines to draw between joints.
    static let bones: [(BodyJoint, BodyJoint)] = [
        (.nose, .neck),
        (.neck, .leftShoulder), (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.neck, .rightShoulder), (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip), (.leftHip, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle),
    ]
}

/// Where a joint is, measured in image heights from the bottom left corner. Both directions
/// use the same unit, because angles would be wrong if x were a fraction of the width.
nonisolated struct JointPosition: Codable, Equatable, Sendable {
    var x: Double
    var y: Double
    /// From 0 to 1.
    var confidence: Double
}

/// Where someone's joints are in one camera frame. Has no joints when nobody was found.
nonisolated struct BodyPose: Codable, Equatable, Sendable {
    /// Joints less certain than this are treated as not seen.
    static let minConfidence = 0.3

    /// In seconds. Only useful for comparing frames.
    var time: Double
    /// The image's width divided by its height.
    var aspectRatio: Double
    var joints: [BodyJoint: JointPosition]

    /// Nil when the joint can't be seen well enough to rely on.
    subscript(joint: BodyJoint) -> JointPosition? {
        joints[joint].flatMap { $0.confidence >= Self.minConfidence ? $0 : nil }
    }
}
