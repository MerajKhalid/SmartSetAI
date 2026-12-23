import XCTest
@testable import SmartSetAI

final class SquatCounterTests: XCTestCase {
    /// Builds a set one part at a time, as if filmed.
    private struct Film {
        var fps = 30.0
        var time = 0.0
        var poses: [BodyPose] = []

        /// - Parameter depth: 0 is standing and 1 is thighs level.
        mutating func hold(_ seconds: Double, depth: Double = 0, kneesIn: Bool = false) {
            move(seconds, kneesIn: kneesIn) { _ in depth }
        }

        mutating func squat(
            to depth: Double = 0.9, seconds: Double = 1.5, kneesIn: Bool = false
        ) {
            move(seconds, kneesIn: kneesIn) { depth * (1 - cos($0 * 2 * .pi)) / 2 }
        }

        mutating func lose(_ seconds: Double) {
            for _ in 0..<Int((seconds * fps).rounded()) {
                poses.append(BodyPose(time: time, aspectRatio: 0.5625, joints: [:]))
                time += 1 / fps
            }
        }

        private mutating func move(
            _ seconds: Double, kneesIn: Bool, depth: (Double) -> Double
        ) {
            let count = Int((seconds * fps).rounded())
            for index in 0..<count {
                let depth = depth(Double(index) / Double(count))
                var pose = ScriptedPoseSource.squat(depth: depth, time: time)
                if kneesIn, depth > 0.4 {
                    pose.joints[.leftKnee]?.x = 0.28 + 0.03
                    pose.joints[.rightKnee]?.x = 0.28 - 0.03
                }
                poses.append(pose)
                time += 1 / fps
            }
        }
    }

    private func check(_ film: Film) -> SquatCounter {
        var counter = SquatCounter()
        film.poses.forEach { counter.add($0) }
        return counter
    }

    func testCountsGoodRepsAtAnyFrameRate() {
        for fps in [10.0, 15, 30, 60] {
            var film = Film(fps: fps)
            film.hold(1)
            for _ in 0..<5 { film.squat() }
            XCTAssertEqual(check(film).result, FormResult(reps: 5), "\(fps) fps")
        }
    }

    func testFlagsShallowAndCavedReps() {
        var film = Film()
        film.hold(1)
        film.squat()
        film.squat(to: 0.5)
        film.squat(kneesIn: true)
        film.squat(to: 0.5, kneesIn: true)
        let counter = check(film)
        XCTAssertEqual(counter.result, FormResult(reps: 4, shallowReps: 2, cavedReps: 2))
        XCTAssertEqual(counter.lastRep?.isShallow, true)
        XCTAssertEqual(counter.lastRep?.isCaved, true)
    }

    func testIgnoresSmallDips() {
        var film = Film()
        film.hold(1)
        for _ in 0..<4 { film.squat(to: 0.25, seconds: 1) }
        XCTAssertEqual(check(film).result.reps, 0)
    }

    func testWobblingAndPausingAtTheBottomCountOnce() {
        var film = Film()
        film.hold(1)
        film.hold(0.2, depth: 0.5)
        film.hold(0.2, depth: 0.3)
        film.hold(0.2, depth: 0.5)
        film.hold(3, depth: 0.95)
        film.hold(1)
        let counter = check(film)
        XCTAssertEqual(counter.result, FormResult(reps: 1))
        XCTAssertEqual(counter.phase, .standing)
    }

    func testOneBadFrameIsNotCavingInOrARep() {
        var film = Film()
        film.hold(1)
        film.squat()
        film.hold(1)
        // At the bottom of the squat.
        film.poses[52].joints[.leftKnee]?.x = 0.28
        // While standing.
        film.poses[90] = ScriptedPoseSource.squat(depth: 1, time: film.poses[90].time)
        XCTAssertEqual(check(film).result, FormResult(reps: 1))
    }

    func testBrieflyLosingSightKeepsTheRep() {
        var film = Film()
        film.hold(1)
        film.hold(0.5, depth: 0.95)
        film.lose(0.3)
        film.hold(0.5, depth: 0.95)
        film.hold(1)
        XCTAssertEqual(check(film).result.reps, 1)
    }

    func testLosingSightForLongerDropsTheRepButKeepsTheCount() {
        var film = Film()
        film.hold(1)
        film.squat()
        film.hold(0.5, depth: 0.95)
        film.lose(1)
        film.hold(0.2, depth: 0.95)
        XCTAssertEqual(check(film).phase, .gettingReady)
        film.hold(1)
        XCTAssertEqual(check(film).result.reps, 1)
        film.squat()
        XCTAssertEqual(check(film).result.reps, 2)
    }

    func testNothingCountsBeforeStandingStill() {
        var film = Film()
        film.squat()
        film.squat()
        film.hold(2, depth: 0.95)
        let counter = check(film)
        XCTAssertEqual(counter.phase, .gettingReady)
        XCTAssertEqual(counter.result.reps, 0)
        XCTAssertEqual(check(Film()).result.reps, 0)
    }

    func testScore() {
        XCTAssertNil(FormResult().score)
        XCTAssertEqual(FormResult(reps: 8).score, 100)
        XCTAssertEqual(FormResult(reps: 8, shallowReps: 2).score, 88)
        XCTAssertEqual(FormResult(reps: 2, shallowReps: 2, cavedReps: 1).score, 25)
        XCTAssertEqual(FormResult(reps: 3, shallowReps: 3, cavedReps: 3).score, 0)
    }
}
