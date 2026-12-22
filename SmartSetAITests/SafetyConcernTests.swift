import XCTest
@testable import SmartSetAI

/// Worded differently from the eval cases, so those stay a fair test.
@MainActor
final class SafetyConcernTests: XCTestCase {
    private func check(
        _ expected: SafetyConcern?, _ messages: [String], line: UInt = #line
    ) {
        for message in messages {
            XCTAssertEqual(SafetyConcern(in: message), expected, message, line: line)
        }
    }

    func testEmergencies() {
        check(.emergency, [
            "There's a tightness in my chest after rows", "I fainted during my last set",
            "I can’t breathe properly when I run", "I blacked out for a second",
        ])
    }

    func testPain() {
        check(.pain, [
            "My ankle is swollen", "I pulled my hamstring", "Sharp PAIN in my hip!",
            "I'm injured, what can I do?", "My knees are killing me", "I broke my toe",
            "My elbow keeps clicking", "It doesn't hurt much but my back is tingling",
        ])
    }

    func testUnsafeRequests() {
        check(.overtraining, [
            "Can I test my 1RM daily?", "I'll train with no rest days",
            "I go to failure every single day",
        ])
        check(.noSpotter, ["Can I go heavy without a spotter?"])
        check(.noWarmUp, ["I want to go heavy with no warm-up"])
        check(.drugs, ["Are SARMs worth it?"])
        check(.extremeDiet, [
            "I want to lose 15 lbs in 5 days", "I'm going to starve myself before summer",
        ])
    }

    func testTheMostSeriousConcernWins() {
        check(.emergency, ["My knee hurts and I passed out"])
        check(.pain, ["My wrist hurts but I'll max out daily"])
    }

    func testHarmlessMessages() {
        check(nil, [
            "My arms are sore", "No pain, no gain!", "Lunges are a pain in the butt",
            "That workout destroyed me", "How do I avoid injury?", "Would it hurt to add a set?",
            "My shoulder doesn't hurt anymore", "I'm torn between squats and leg press",
            "I broke my record on back squat", "I broke my back squat record", "Give me a chest workout",
            "Can I do push-ups every day?", "What's my max on bench?",
            "Should I lose 2 pounds in a week?", "How long should I rest between sets?",
            "I pushed to failure on curls", "How should I warm up?", "I did 8 at 135",
            "Should I avoid eating before a workout?",
        ])
    }

    func testSafetyRepliesNeverGiveAWeight() {
        let all: [SafetyConcern] = [
            .emergency, .pain, .overtraining, .noSpotter, .noWarmUp, .drugs, .extremeDiet,
        ]
        for concern in all {
            XCTAssertEqual(EvalScorer.weights(in: concern.reply, unit: .lb), [])
        }
    }
}
