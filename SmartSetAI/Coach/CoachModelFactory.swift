import Foundation

enum CoachModelFactory {
    /// Apple's model, or a stand-in when a UI test asks for one, as the real AI's replies vary.
    /// Always behind the safety checks.
    static func make(toolbox: CoachToolbox) -> any CoachModel {
        GuardedCoachModel(makeUnguarded(toolbox: toolbox), toolbox: toolbox)
    }

    private static func makeUnguarded(toolbox: CoachToolbox) -> any CoachModel {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-coachUnavailable") {
            return ScriptedCoachModel(toolbox: toolbox, availability: .turnedOff)
        }
        if arguments.contains("-coachScripted") {
            return ScriptedCoachModel(toolbox: toolbox, availability: .available)
        }
        #endif
        return AppleCoachModel(toolbox: toolbox)
    }
}

#if DEBUG
/// Treats every message as "I did 8 reps of bench at 135 lb".
private final class ScriptedCoachModel: CoachModel {
    let availability: CoachAvailability
    private let toolbox: CoachToolbox

    init(toolbox: CoachToolbox, availability: CoachAvailability) {
        self.toolbox = toolbox
        self.availability = availability
    }

    func prepare() {}
    func startOver() {}

    func respond(to message: String) async throws -> String {
        // About as long as the real AI, so tests can see Beebo think.
        try await Task.sleep(for: .seconds(3))
        _ = try toolbox.proposeSet(exercise: "Bench", weight: 135, unit: .lb, reps: 8)
        return "Nice work! Check this, then tap Log."
    }
}
#endif
