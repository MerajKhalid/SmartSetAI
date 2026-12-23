import Foundation

/// Counts squats and checks each one, from body positions seen from the front with the camera at
/// knee height. The limits were chosen from recordings of real sets, which are used as tests.
nonisolated struct SquatCounter: Sendable {
    enum Phase: Equatable, Sendable {
        /// Waiting for the person to stand still, to learn how tall their thighs look.
        case gettingReady
        case standing
        case squatting
    }

    /// Thigh angles in degrees, where 90 is standing and 0 is level.
    private enum Limit {
        /// Lower than this starts a rep. Small dips stay above it.
        static let down = 41.0
        /// Higher than this ends it. Far from `down`, so that wobbling can't count twice.
        static let up = 58.0
        /// A rep has to get at least this low to be deep enough. Above 0 because the camera
        /// places hips a little higher than where the thigh really bends.
        static let deep = 22.0
    }

    private enum Seconds {
        static let standStill = 0.6
        static let maxLost = 0.5
        /// Anything quicker is a mistake in tracking.
        static let minRep = 0.2
        static let minKneesIn = 0.15
    }

    private(set) var phase = Phase.gettingReady
    private(set) var result = FormResult()
    /// What was wrong with the latest rep. Nil before the first.
    private(set) var lastRep: (isShallow: Bool, isCaved: Bool)?

    private var standingThigh = 0.0
    private var lastSeen: Double?
    private var recent: [(time: Double, thigh: Double, torso: Double)] = []
    private var repStart = 0.0
    private var lowest = 90.0
    private var kneesInTime = 0.0

    mutating func add(_ pose: BodyPose) {
        guard let thigh = PoseMath.thighHeight(pose), let torso = PoseMath.torsoHeight(pose) else {
            if let lastSeen, pose.time - lastSeen > Seconds.maxLost { startAgain() }
            return
        }
        // Checked here too, in case no pictures arrived at all for a while.
        if let lastSeen, pose.time - lastSeen > Seconds.maxLost { startAgain() }
        let elapsed = pose.time - (lastSeen ?? pose.time)
        lastSeen = pose.time

        measureStanding(time: pose.time, thigh: thigh, torso: torso)
        guard phase != .gettingReady,
              let tilt = PoseMath.tilt(height: thigh, length: standingThigh)
        else { return }

        if phase == .standing, tilt < Limit.down {
            phase = .squatting
            repStart = pose.time
            lowest = tilt
            kneesInTime = 0
        }
        guard phase == .squatting else { return }
        lowest = min(lowest, tilt)
        if tilt < Limit.down, PoseMath.kneesAreIn(pose) == true { kneesInTime += elapsed }
        if tilt > Limit.up {
            if pose.time - repStart >= Seconds.minRep { finishRep() }
            phase = .standing
        }
    }

    private mutating func finishRep() {
        let isShallow = lowest > Limit.deep
        let isCaved = kneesInTime >= Seconds.minKneesIn
        result.reps += 1
        if isShallow { result.shallowReps += 1 }
        if isCaved { result.cavedReps += 1 }
        lastRep = (isShallow, isCaved)
    }

    /// Forgets an unfinished rep and how the person looked standing, but keeps the count.
    private mutating func startAgain() {
        phase = .gettingReady
        lastSeen = nil
        recent = []
    }

    /// Measured again each time they stand still, because people look bigger as they get closer.
    private mutating func measureStanding(time: Double, thigh: Double, torso: Double) {
        recent.append((time, thigh, torso))
        // Keeps one from before the window, so that it's always long enough.
        while recent.count > 2, time - recent[1].time >= Seconds.standStill { recent.removeFirst() }
        guard time - recent[0].time >= Seconds.standStill else { return }
        let thighs = recent.map(\.thigh).sorted()
        let middle = thighs[thighs.count / 2]
        // Upright thighs look about as tall as the body from hips to neck. Checking that stops a
        // pause at the bottom of a squat from being mistaken for standing.
        guard thighs[thighs.count - 1] - thighs[0] < 0.08 * middle,
              recent.allSatisfy({ $0.thigh > 0.8 * $0.torso && $0.torso > 0 })
        else { return }
        standingThigh = middle
        if phase == .gettingReady { phase = .standing }
    }
}
