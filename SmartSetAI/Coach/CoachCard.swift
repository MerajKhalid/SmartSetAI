import Foundation

struct SetProposal: Equatable {
    let exercise: String
    let weightKg: Double
    let reps: Int
}

/// Something shown under a reply that comes from the app's own code rather than the AI.
struct CoachCard: Identifiable, Equatable {
    enum Content: Equatable {
        /// The engine's own words, so the reason is always given exactly.
        case recommendation(exercise: String, title: String?, reason: String)
        /// Shown next to a recommendation, and never part of it.
        case recovery(advice: String)
        case set(SetProposal)
        case plan(PlanProposal)
    }

    enum State { case waiting, done, dismissed }

    let id = UUID()
    let content: Content
    var state = State.waiting

    /// True for cards that save something once the user agrees.
    var needsConfirming: Bool {
        switch content {
        case .recommendation, .recovery: false
        case .set, .plan: true
        }
    }
}
