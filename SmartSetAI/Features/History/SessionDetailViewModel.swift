import Foundation
import Observation

@Observable
final class SessionDetailViewModel {
    let date: Date
    private(set) var groups: [ExerciseGroup] = []
    var errorMessage: String?

    @ObservationIgnored private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository, date: Date) {
        self.repository = repository
        self.date = date
    }

    func load() {
        do {
            groups = ExerciseGroup.make(from: try repository.session(on: date)?.sets ?? [])
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
