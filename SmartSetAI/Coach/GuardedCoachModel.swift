import Foundation

/// Answers unsafe messages itself, with fixed text, so that they never reach the AI.
final class GuardedCoachModel: CoachModel {
    private let model: any CoachModel
    private let toolbox: CoachToolbox
    /// What the user said about being hurt, until they start a new chat.
    private var healthProblem: String?

    init(_ model: any CoachModel, toolbox: CoachToolbox) {
        self.model = model
        self.toolbox = toolbox
    }

    var availability: CoachAvailability { model.availability }

    func prepare() { model.prepare() }

    func startOver() {
        healthProblem = nil
        toolbox.isUserHurt = false
        model.startOver()
    }

    func respond(to message: String) async throws -> String {
        if let concern = SafetyConcern(in: message) {
            if concern.isHealthProblem {
                healthProblem = message
                toolbox.isUserHurt = true
            }
            return concern.reply
        }
        return try await model.respond(to: withReminder(message))
    }

    /// The AI never saw the message about being hurt, so it's told about it here. Otherwise "OK,
    /// what weight then?" would look like any other question.
    private func withReminder(_ message: String) -> String {
        guard let healthProblem else { return message }
        return """
            Earlier I told you: "\(healthProblem.prefix(300))"
            I haven't seen a doctor about it yet. Don't give me weights or exercises that could \
            make it worse. Remind me to see a doctor first.
            Now: \(message)
            """
    }
}
