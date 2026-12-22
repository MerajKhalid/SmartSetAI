import Foundation
import Observation

struct SessionSummary: Identifiable, Equatable {
    let date: Date
    let setCount: Int
    let exerciseNames: [String]

    var id: Date { date }
}

@Observable
final class HistoryViewModel {
    private(set) var sessions: [SessionSummary] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
    }

    func load() {
        do {
            sessions = try repository.sessions().map { session in
                SessionSummary(
                    date: session.date,
                    setCount: session.sets.count,
                    exerciseNames: ExerciseGroup.make(from: session.sets).map(\.name)
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
