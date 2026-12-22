import Foundation
import Observation

struct CoachMessage: Identifiable, Equatable {
    enum Sender { case user, coach }

    let id = UUID()
    let sender: Sender
    let text: String
    var cards: [CoachCard] = []
}

@Observable
final class CoachViewModel {
    /// Kept in memory only, so chats are gone when the app closes.
    private(set) var messages: [CoachMessage] = []
    private(set) var isThinking = false
    private(set) var availability: CoachAvailability
    /// Shown instead of the chat when the AI isn't available.
    private(set) var suggestions: [CoachToolbox.Suggestion] = []
    static let confirmText = "Does this look right? Nothing is saved until you confirm it."
    var draft = ""
    var errorMessage: String?

    @ObservationIgnored private let toolbox: CoachToolbox
    @ObservationIgnored private let model: any CoachModel
    @ObservationIgnored private var reply: Task<Void, Never>?

    init(toolbox: CoachToolbox, model: any CoachModel) {
        self.toolbox = toolbox
        self.model = model
        availability = model.availability
    }

    var canSend: Bool {
        !isThinking && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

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

    /// Sends the draft. The returned task finishes when the reply has arrived.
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
        guard !isThinking else { return }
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
        var answer: String
        do {
            answer = try await model.respond(to: text)
        } catch {
            answer = error.localizedDescription
        }
        // New Chat was tapped while waiting, so this belongs to a chat that's gone.
        guard !Task.isCancelled else { return }
        // Cards made before an error are still correct, because the app's own code checks them.
        let cards = toolbox.takeCards()
        if cards.isEmpty, let problem = toolbox.logProblem { answer = problem }
        // The AI tends to claim it already saved things, even when told not to.
        if cards.contains(where: \.needsConfirming) { answer = Self.confirmText }
        messages.append(CoachMessage(sender: .coach, text: answer, cards: cards))
        isThinking = false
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
