import SwiftUI

/// Where Beebo's arms and eyes are. Changing from one pose to another can be animated.
/// Points are in the drawing's own units: 0 is his middle, and y goes down from 0 to 240.
@Animatable
struct BeeboPose: Equatable {
    var leftElbow: CGPoint
    var leftHand: CGPoint
    var rightElbow: CGPoint
    var rightHand: CGPoint
    /// How far the eyes look away from the middle.
    var gaze = CGPoint.zero
    /// 1 is wide open, 0 is closed.
    var eyeOpenness: CGFloat = 1
    /// 1 squeezes the eyes shut, as in "> <".
    var squint: CGFloat = 0
    /// How visible the barbell between his hands is.
    var barbell: CGFloat = 0
    /// In degrees.
    var headTilt: CGFloat = 0

    /// Holding the barbell overhead.
    static let lifting = BeeboPose(
        leftElbow: CGPoint(x: -76, y: 98), leftHand: CGPoint(x: -76, y: 30),
        rightElbow: CGPoint(x: 76, y: 98), rightHand: CGPoint(x: 76, y: 30),
        squint: 1, barbell: 1
    )
    static let standing = BeeboPose(
        leftElbow: CGPoint(x: -64, y: 158), leftHand: CGPoint(x: -60, y: 192),
        rightElbow: CGPoint(x: 64, y: 158), rightHand: CGPoint(x: 60, y: 192)
    )
    /// A hand on his chin, looking up.
    static let thinking = BeeboPose(
        leftElbow: CGPoint(x: -64, y: 160), leftHand: CGPoint(x: -16, y: 168),
        rightElbow: CGPoint(x: 66, y: 164), rightHand: CGPoint(x: 26, y: 120),
        gaze: CGPoint(x: 7, y: -8), headTilt: 5
    )
    /// One hand up, as when explaining something.
    static let talking = BeeboPose(
        leftElbow: CGPoint(x: -64, y: 158), leftHand: CGPoint(x: -60, y: 192),
        rightElbow: CGPoint(x: 74, y: 156), rightHand: CGPoint(x: 90, y: 114)
    )

    /// Holding on to an edge below his chin.
    static let peeking = BeeboPose(
        leftElbow: CGPoint(x: -84, y: 140), leftHand: CGPoint(x: -80, y: 127),
        rightElbow: CGPoint(x: 84, y: 140), rightHand: CGPoint(x: 80, y: 127)
    )

    static func of(_ mood: BeeboMood) -> BeeboPose {
        switch mood {
        case .hello, .proud: return .lifting
        case .thinking: return .thinking
        case .talking: return .talking
        case .listening: return .standing
        case .asleep:
            var pose = standing
            pose.eyeOpenness = 0
            pose.headTilt = -6
            return pose
        }
    }
}
