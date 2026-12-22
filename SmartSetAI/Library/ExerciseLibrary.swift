import Foundation

/// What to offer for an exercise in a workout that needs missing equipment.
struct SwapSuggestion: Equatable {
    let missing: Equipment
    /// Names of substitutes, best first. Empty if nothing fits.
    let options: [String]
}

/// The built-in, read-only list of exercises.
final class ExerciseLibrary {
    /// Loaded once, the first time it's used.
    static let bundled: ExerciseLibrary = {
        // The file ships inside the app and is covered by a test, so failing here can only
        // mean the app was built incorrectly.
        guard let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
              let library = try? ExerciseLibrary(data: Data(contentsOf: url))
        else { fatalError("exercises.json is missing or unreadable") }
        return library
    }()

    /// These don't suit logging weight × reps.
    private static let excludedCategories: Set<String> = ["stretching", "cardio"]
    static let maxSubstitutes = 5

    /// A to Z.
    let exercises: [LibraryExercise]
    private let byName: [String: LibraryExercise]
    private let nameKeys: [LibraryExercise.ID: String]

    convenience init(data: Data) throws {
        self.init(exercises: try JSONDecoder().decode([LibraryExercise].self, from: data)
            .filter { !Self.excludedCategories.contains($0.category) })
    }

    init(exercises: [LibraryExercise]) {
        self.exercises = exercises.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        byName = Dictionary(exercises.map { ($0.name.lowercased(), $0) }) { first, _ in first }
        nameKeys = Dictionary(exercises.map { ($0.id, Self.searchKey($0.name)) }) { first, _ in first }
    }

    /// Nil for exercises the user made up.
    func exercise(named name: String) -> LibraryExercise? {
        byName[name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()]
    }

    /// - Parameters:
    ///   - text: Every word must appear in the name or main muscle, in any order, so "chest
    ///     press" finds bench presses. Blank matches everything.
    ///   - equipment: Matches exercises using any of these. Empty matches everything.
    ///   - available: If given, leaves out exercises that need other equipment.
    /// - Returns: Exercises whose name alone matches, A to Z, then the others, A to Z.
    func search(
        _ text: String = "", muscle: Muscle? = nil, equipment: Set<Equipment> = [],
        available: AvailableEquipment? = nil
    ) -> [LibraryExercise] {
        let words = Self.searchKey(text).split(whereSeparator: \.isWhitespace)
        let matches = exercises.filter { exercise in
            (muscle.map(exercise.primaryMuscles.contains) ?? true)
                && (equipment.isEmpty || equipment.contains(exercise.equipment))
                && (available.map { $0[exercise.equipment] } ?? true)
                && words.allSatisfy { word in
                    nameKeys[exercise.id, default: ""].contains(word)
                        || exercise.primaryMuscles.contains { $0.rawValue.contains(word) }
                }
        }
        let isNameMatch = { (exercise: LibraryExercise) in
            words.allSatisfy { self.nameKeys[exercise.id, default: ""].contains($0) }
        }
        return matches.filter(isNameMatch) + matches.filter { !isNameMatch($0) }
    }

    /// The best alternatives that work the same main muscle with the equipment available.
    /// - Parameters:
    ///   - equipment: If not empty, suggests only exercises using one of these.
    ///   - excluding: Names not to suggest, such as those already in the workout.
    func substitutes(
        for exercise: LibraryExercise, available: AvailableEquipment,
        equipment: Set<Equipment> = [], excluding: [String] = []
    ) -> [LibraryExercise] {
        let excluded = Set(excluding.map { $0.lowercased() })
        let nameWords = Self.movementWords(exercise.name)
        return exercises
            .filter {
                $0.id != exercise.id
                    && available[$0.equipment]
                    && (equipment.isEmpty || equipment.contains($0.equipment))
                    && !excluded.contains($0.name.lowercased())
                    && !Set($0.primaryMuscles).isDisjoint(with: exercise.primaryMuscles)
            }
            .map { ($0, Self.similarity(of: $0, to: exercise, nameWords: nameWords)) }
            // `exercises` is already A to Z, and sorting keeps that order for ties.
            .sorted { $0.1.lexicographicallyPrecedes($1.1, by: >) }
            .prefix(Self.maxSubstitutes)
            .map(\.0)
    }

    /// Nil if the exercise can be done, or isn't in the library.
    func swapSuggestion(
        for name: String, available: AvailableEquipment, excluding: [String]
    ) -> SwapSuggestion? {
        guard let exercise = exercise(named: name), !available[exercise.equipment]
        else { return nil }
        return SwapSuggestion(
            missing: exercise.equipment,
            options: substitutes(for: exercise, available: available, excluding: excluding)
                .map(\.name)
        )
    }

    // MARK: - Helpers

    /// Compared from first to last, so an earlier number always matters more than later ones.
    private static func similarity(
        of candidate: LibraryExercise, to exercise: LibraryExercise, nameWords: Set<String>
    ) -> [Double] {
        let words = movementWords(candidate.name)
        let allWords = words.union(nameWords).count
        // The share of words in common, so "Bench Press" beats a longer, more specific name.
        let nameMatch = allWords == 0
            ? 0 : Double(words.intersection(nameWords).count) / Double(allWords)
        let sharedMuscles = Set(candidate.secondaryMuscles).intersection(exercise.secondaryMuscles)
        return [
            nameMatch,
            candidate.force == exercise.force ? 1 : 0,
            candidate.mechanic == exercise.mechanic ? 1 : 0,
            Double(sharedMuscles.count),
            candidate.level == exercise.level ? 1 : 0,
        ]
    }

    /// Words that say which equipment or grip is used, rather than what the movement is.
    private static let ignoredWords: Set<String> = [
        "barbell", "dumbbell", "dumbbells", "kettlebell", "kettlebells", "cable", "machine",
        "smith", "band", "bands", "bar", "ez", "medium", "grip", "with", "the", "a", "and", "on",
        "to", "of", "version",
    ]

    private static func movementWords(_ name: String) -> Set<String> {
        Set(searchKey(name).split { !$0.isLetter && !$0.isNumber }.map(String.init))
            .subtracting(ignoredWords)
    }

    private static func searchKey(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}
