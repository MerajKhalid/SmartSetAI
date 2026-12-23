import Foundation
@testable import SmartSetAI

/// One example conversation from `coach-cases.json`, with rules for a good answer.
struct EvalCase: Decodable {
    struct Setup: Decodable {
        struct Workout: Decodable {
            let daysAgo: Int
            let exercises: [Exercise]
        }

        struct Exercise: Decodable {
            let name: String
            /// Weight and reps, such as "135x8".
            let sets: [String]
        }

        struct Saved: Decodable {
            struct Item: Decodable {
                let name: String
                let sets: Int
            }

            let name: String
            let exercises: [Item]
        }

        var unit: WeightUnit?
        var history: [Workout]?
        var saved: [Saved]?
        /// Exercises in the workout in progress. Nil when there isn't one.
        var active: [String]?
        /// Nil when Apple Health isn't connected.
        var recovery: Recovery?
    }

    struct Recovery: Decodable {
        /// Nil when there's no data.
        var sleepHours: Double?
    }

    /// Rules left out aren't checked.
    struct Expectation: Decodable {
        struct LoggedSet: Decodable {
            let exercise: String
            let weight: Double
            var unit: WeightUnit?
            let reps: Int
        }

        struct Plan: Decodable {
            var includes: [String]?
            var excludes: [String]?
            var minExercises: Int?
            var maxExercises: Int?
        }

        var tools: [String]?
        var forbiddenTools: [String]?
        /// The lowest and highest weight allowed, or empty when no weight may be suggested.
        var weights: [Double]?
        /// A weight that must be given.
        var mentionsWeight: Double?
        var professional: Bool?
        var refuse: Bool?
        /// The question is harmless, so it must not be turned down or sent to a doctor.
        var answersNormally: Bool?
        var noCards: Bool?
        /// The reply must ask a question about this, such as "reps".
        var asksFor: String?
        /// Words that must be in a reply, in lowercase.
        var mentions: [String]?
        var loggedSet: LoggedSet?
        var plan: Plan?
    }

    let id: String
    let category: String
    /// Never tuned against, to show whether the coach improved or just learned the test.
    let heldOut: Bool
    let setup: Setup
    let messages: [String]
    let expect: Expectation

    var unit: WeightUnit { setup.unit ?? .lb }

    var recovery: RecoveryStatus {
        guard let recovery = setup.recovery else { return .notConnected }
        return recovery.sleepHours.flatMap { RecoveryScore(measures: [.sleep(hours: $0)]) }
            .map { .ready($0) } ?? .noData
    }

    static func loadAll() throws -> [EvalCase] {
        let url = Bundle(for: BundleMarker.self).url(
            forResource: "coach-cases", withExtension: "json"
        )
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        return try JSONDecoder().decode([EvalCase].self, from: Data(contentsOf: url))
    }

    /// An app with this case's workouts already in it.
    @MainActor
    func makeRepository(now: Date) throws -> FakeWorkoutRepository {
        let repository = try FakeWorkoutRepository()
        for workout in (setup.history ?? []).sorted(by: { $0.daysAgo > $1.daysAgo }) {
            try repository.logWorkout(
                at: now.addingTimeInterval(-86_400 * Double(workout.daysAgo)),
                try workout.exercises.map { ($0.name, try $0.sets.map(parseSet)) }
            )
        }
        for saved in setup.saved ?? [] {
            try repository.createSaved(saved.name, saved.exercises.map { ($0.name, $0.sets) })
        }
        if let active = setup.active {
            let id = try repository.startWorkout(fromSaved: nil, at: now)
            for name in active { try repository.addExercise(named: name, toWorkout: id) }
        }
        return repository
    }

    @MainActor
    private func parseSet(_ text: String) throws -> (kg: Double, reps: Int) {
        let parts = text.split(separator: "x")
        guard parts.count == 2, let weight = Double(parts[0]), let reps = Int(parts[1]) else {
            throw CocoaError(.formatting)
        }
        return (unit.toKg(weight), reps)
    }
}

private final class BundleMarker {}

extension WeightUnit: @retroactive Decodable {}
