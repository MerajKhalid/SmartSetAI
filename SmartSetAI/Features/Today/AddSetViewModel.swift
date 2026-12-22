import Foundation
import Observation

@Observable
final class AddSetViewModel {
    var exerciseName = ""
    var weightText = ""
    var repsText = ""
    var lastRepDifficulty: Int?
    var errorMessage: String?
    private(set) var exerciseNames: [String] = []

    let unit: WeightUnit
    @ObservationIgnored private let repository: any WorkoutRepository
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let numberFormatter: NumberFormatter

    init(
        repository: any WorkoutRepository,
        unit: WeightUnit,
        locale: Locale = .current,
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.unit = unit
        self.now = now
        // Uses the locale because many regions type "62,5" rather than "62.5".
        numberFormatter = NumberFormatter()
        numberFormatter.numberStyle = .decimal
        numberFormatter.locale = locale
    }

    var canSave: Bool {
        !trimmedName.isEmpty && weight != nil && reps != nil && isDifficultyValid
    }

    /// Saved exercises matching what's typed. Empty once the name matches one exactly.
    var suggestions: [String] {
        guard !trimmedName.isEmpty else { return exerciseNames }
        guard !exerciseNames.contains(trimmedName) else { return [] }
        return exerciseNames.filter { $0.localizedCaseInsensitiveContains(trimmedName) }
    }

    func load() {
        do {
            exerciseNames = try repository.exercises().map(\.name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns true if the set was saved.
    func save() -> Bool {
        guard canSave, let weight, let reps else { return false }
        do {
            try repository.addSet(
                exerciseName: trimmedName,
                weightKg: unit.toKg(weight),
                reps: reps,
                lastRepDifficulty: lastRepDifficulty,
                date: now()
            )
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private var trimmedName: String {
        exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var weight: Double? {
        guard let value = number(from: weightText), value.isFinite, value >= 0 else { return nil }
        return value
    }

    private var reps: Int? {
        guard let value = number(from: repsText), let whole = Int(exactly: value), whole >= 1
        else { return nil }
        return whole
    }

    private var isDifficultyValid: Bool {
        lastRepDifficulty.map { (1...10).contains($0) } ?? true
    }

    private func number(from text: String) -> Double? {
        numberFormatter.number(from: text.trimmingCharacters(in: .whitespaces))?.doubleValue
    }
}
