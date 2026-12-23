import Foundation
import Observation

struct CoachMessage: Identifiable, Equatable {
    enum Sender { case user, coach }

    let id = UUID()
    let sender: Sender
    let text: String
    var cards: [CoachCard] = []
    /// How many letters have been typed so far. Nil once the reply is complete.
    var typedCount: Int?
}

@Observable
final class CoachViewModel {
    /// Kept in memory only, so chats are gone when the app closes.
    private(set) var messages: [CoachMessage] = []
    private(set) var isThinking = false
    private(set) var isTyping = false
    private(set) var availability: CoachAvailability
    /// Shown instead of the chat when the AI isn't available.
    private(set) var suggestions: [CoachToolbox.Suggestion] = []
    static let confirmText = "Does this look right? Nothing is saved until you confirm it."
    var draft = ""
    var pace: ReplyPace
    var errorMessage: String?

    @ObservationIgnored private let toolbox: CoachToolbox
    @ObservationIgnored private let model: any CoachModel
    @ObservationIgnored private var reply: Task<Void, Never>?

    init(toolbox: CoachToolbox, model: any CoachModel, pace: ReplyPace = .instant) {
        self.toolbox = toolbox
        self.model = model
        self.pace = pace
        availability = model.availability
    }

    var canSend: Bool {
        !isReplying && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// What Beebo shows he's doing.
    var mood: BeeboMood {
        if isThinking { return .thinking }
        if isTyping { return .talking }
        guard let last = messages.last else { return .hello }
        return last.cards.contains { $0.state == .done } ? .proud : .listening
    }

    private var isReplying: Bool { isThinking || isTyping }

    /// Checks again each time, because the AI can be turned on or finish downloading.
    func load() {
        availability = model.availability
        guard availability != .available else {
            model.prepare()
            return
        }
        do {
            suggestions = try toolbox.recentSuggestions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Sends the draft. The returned task finishes when the reply is complete.
    @discardableResult
    func send() -> Task<Void, Never>? {
        guard canSend else { return nil }
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        draft = ""
        messages.append(CoachMessage(sender: .user, text: text))
        isThinking = true
        toolbox.startReply(to: text)
        let task = Task { await getReply(to: text) }
        reply = task
        return task
    }

    func ask(_ question: String) {
        guard !isReplying else { return }
        draft = question
        send()
    }

    func newChat() {
        reply?.cancel()
        reply = nil
        model.startOver()
        toolbox.startOver()
        messages = []
        isThinking = false
        isTyping = false
    }

    // MARK: - Cards

    func confirm(_ card: CoachCard) {
        guard state(of: card) == .waiting else { return }
        do {
            try toolbox.apply(card)
            setState(.done, of: card)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func dismiss(_ card: CoachCard) {
        guard state(of: card) == .waiting else { return }
        setState(.dismissed, of: card)
    }

    func missingEquipment(for exercise: String) -> Equipment? {
        toolbox.missingEquipment(for: exercise)
    }

    // MARK: - Helpers

    private func getReply(to text: String) async {
        let earliest = ContinuousClock.now + pace.thinking
        var answer: String
        do {
            answer = try await model.respond(to: text)
        } catch {
            answer = error.localizedDescription
        }
        try? await Task.sleep(until: earliest)
        // New Chat was tapped while waiting, so this belongs to a chat that's gone.
        guard !Task.isCancelled else { return }
        // Cards made before an error are still correct, because the app's own code checks them.
        let cards = toolbox.takeCards()
        if cards.isEmpty, let problem = toolbox.logProblem { answer = problem }
        // The AI tends to claim it already saved things, even when told not to.
        let needsConfirming = cards.contains(where: \.needsConfirming)
        if needsConfirming { answer = Self.confirmText }
        if let warning = toolbox.leapWarning {
            answer = needsConfirming ? "\(warning) \(answer)" : warning
        }
        isThinking = false
        await type(CoachMessage(sender: .coach, text: answer, cards: cards))
    }

    /// The whole reply is there from the start. The screen only shows the typed part.
    private func type(_ message: CoachMessage) async {
        messages.append(message)
        guard pace.longestTyping > .zero else { return }
        let index = messages.count - 1
        let count = message.text.count
        isTyping = true
        for typed in stride(from: 0, to: count, by: pace.lettersPerStep(for: count)) {
            messages[index].typedCount = typed
            try? await Task.sleep(for: ReplyPace.step)
            // New Chat was tapped, so the message is gone.
            guard !Task.isCancelled else { return }
        }
        messages[index].typedCount = nil
        isTyping = false
    }

    /// Looked up by id, because the card a button holds may be out of date.
    private func state(of card: CoachCard) -> CoachCard.State? {
        messages.flatMap(\.cards).first { $0.id == card.id }?.state
    }

    private func setState(_ state: CoachCard.State, of card: CoachCard) {
        for message in messages.indices {
            if let index = messages[message].cards.firstIndex(where: { $0.id == card.id }) {
                messages[message].cards[index].state = state
            }
        }
    }
}
