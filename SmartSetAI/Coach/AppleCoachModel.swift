import Foundation
import FoundationModels

/// The coach using Apple's model, which runs entirely on the device.
final class AppleCoachModel: CoachModel {
    private let toolbox: CoachToolbox
    private let model = SystemLanguageModel.default
    private var session: LanguageModelSession?
    /// The unit the session's instructions mention.
    private var sessionUnit: WeightUnit?
    private var lastExchange: (question: String, answer: String)?

    init(toolbox: CoachToolbox) {
        self.toolbox = toolbox
    }

    var availability: CoachAvailability {
        switch model.availability {
        case .available: model.supportsLocale() ? .available : .languageNotSupported
        case .unavailable(.deviceNotEligible): .deviceNotSupported
        case .unavailable(.appleIntelligenceNotEnabled): .turnedOff
        case .unavailable(.modelNotReady): .downloading
        case .unavailable: .deviceNotSupported
        }
    }

    static func instructions(unit: WeightUnit) -> String {
        """
        You are Beebo, a friendly little robot who coaches strength training in a workout app. \
        Use warm, everyday words, but always follow the rules below. Answer in one to three short \
        sentences, without lists or markdown.
        - For general fitness questions that aren't about the user's own training, just answer. \
        Don't call tools.
        - For any question about what weight to use, also after a break or for a deload week, call \
        getProgressionRecommendation. Say both \
        the weight and the reason. Never make up a weight, and never say how many reps to do.
        - For questions about past workouts, call getWorkoutHistory. Never make up numbers.
        - When the user says they did a set, call logSet. If the exercise, weight or reps is \
        missing, ask for it. Weights are in \(unit.rawValue) unless the user says otherwise.
        - To make a workout, call createWorkout. To change a saved one, call getSavedWorkouts, \
        then changeWorkout.
        - You can't save anything yourself. After logSet, createWorkout or changeWorkout, ask the \
        user to check the card and tap its button. Never say it was logged, created or updated.
        - If the user plans to lift much more than last time, say it isn't safe.
        - If the user mentions pain or an injury, tell them to stop and see a doctor or physical \
        therapist, and don't suggest exercises or weights.
        """
    }

    func prepare() {
        guard availability == .available else { return }
        currentSession().prewarm()
    }

    func startOver() {
        session = nil
        lastExchange = nil
    }

    func respond(to message: String) async throws -> String {
        let isContinuing = session != nil && lastExchange != nil
        do {
            let answer: String
            do {
                answer = try await ask(message)
            } catch where Self.isWorthRetrying(error, isContinuing: isContinuing) {
                try Task.checkCancellation()
                // Starts a new conversation that knows only the last exchange, if any.
                session = nil
                toolbox.clearCards()
                answer = try await ask(withLastExchange(message))
            }
            try Task.checkCancellation()
            lastExchange = (message, answer)
            return answer
        } catch {
            if Task.isCancelled { throw CancellationError() }
            // A failed exchange can leave the session unusable, for example when it's full.
            session = nil
            throw Self.friendly(error)
        }
    }

    private func ask(_ prompt: String) async throws -> String {
        // A low temperature makes it stick to the tools' answers.
        try await currentSession()
            .respond(to: prompt, options: GenerationOptions(temperature: 0.3)).content
    }

    private func currentSession() -> LanguageModelSession {
        let unit = toolbox.unit
        if let session, sessionUnit == unit { return session }
        let new = LanguageModelSession(
            model: model, tools: toolbox.tools, instructions: Self.instructions(unit: unit)
        )
        session = new
        sessionUnit = unit
        return new
    }

    private func withLastExchange(_ message: String) -> String {
        guard let lastExchange else { return message }
        return """
            Earlier I said: \(lastExchange.question.prefix(500))
            You answered: \(lastExchange.answer.prefix(500))
            Now: \(message)
            """
    }

    /// Whether an error can mean that the conversation is too long. In iOS 26.5 a full
    /// conversation is often reported as an unnamed error rather than the documented one.
    static func mayBeFull(_ error: Error) -> Bool {
        if case LanguageModelSession.GenerationError.exceededContextWindowSize = error { return true }
        return !(error is LanguageModelSession.GenerationError)
            && !(error is LanguageModelSession.ToolCallError) && !(error is CancellationError)
    }

    /// Unnamed errors also happen at random, so they're worth one more try even in a new
    /// conversation. If a new one is truly full, the message itself is too long.
    static func isWorthRetrying(_ error: Error, isContinuing: Bool) -> Bool {
        mayBeFull(error) && (isContinuing || !(error is LanguageModelSession.GenerationError))
    }

    private static func friendly(_ error: Error) -> Error {
        if let error = error as? LanguageModelSession.ToolCallError { return error.underlyingError }
        guard let error = error as? LanguageModelSession.GenerationError else {
            return CoachError.other
        }
        return switch error {
        case .guardrailViolation, .refusal: CoachError.declined
        case .exceededContextWindowSize: CoachError.tooLong
        case .rateLimited, .concurrentRequests: CoachError.busy
        case .unsupportedLanguageOrLocale: CoachError.languageNotSupported
        case .assetsUnavailable: CoachError.unavailable
        default: CoachError.other
        }
    }
}
