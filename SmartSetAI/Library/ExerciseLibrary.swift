import Foundation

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
    static let maxSimilar = 10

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
    ///   - available: If given, leaves out exercises that need other equipment.
    /// - Returns: An exact name first, then other names that match, then muscle matches. Each
    ///   group is A to Z.
    func search(
        _ text: String = "", muscle: Muscle? = nil, available: AvailableEquipment? = nil
    ) -> [LibraryExercise] {
        let words = Self.searchKey(text).split(whereSeparator: \.isWhitespace)
        let matches = exercises.filter { exercise in
            (muscle.map(exercise.primaryMuscles.contains) ?? true)
                && (available.map { $0[exercise.equipment] } ?? true)
                && words.allSatisfy { word in
                    nameKeys[exercise.id, default: ""].contains(word)
                        || exercise.primaryMuscles.contains { $0.rawValue.contains(word) }
                }
        }
        let isNameMatch = { (exercise: LibraryExercise) in
            words.allSatisfy { self.nameKeys[exercise.id, default: ""].contains($0) }
        }
        let exact = exercise(named: text)
        let others = matches.filter { $0 != exact }
        return matches.filter { $0 == exact }
            + others.filter(isNameMatch) + others.filter { !isNameMatch($0) }
    }

    /// The best alternatives that work the same main muscle with the equipment available.
    /// - Parameter excluding: Names not to suggest, such as those already in the workout.
    func substitutes(
        for exercise: LibraryExercise, available: AvailableEquipment, excluding: [String] = [],
        limit: Int = maxSubstitutes
    ) -> [LibraryExercise] {
        let excluded = Set(excluding.map { $0.lowercased() })
        let nameWords = Self.movementWords(exercise.name)
        return exercises
            .filter {
                $0.id != exercise.id
                    && available[$0.equipment]
                    && !excluded.contains($0.name.lowercased())
                    && !Set($0.primaryMuscles).isDisjoint(with: exercise.primaryMuscles)
            }
            .map { ($0, Self.similarity(of: $0, to: exercise, nameWords: nameWords)) }
            // `exercises` is already A to Z, and sorting keeps that order for ties.
            .sorted { $0.1.lexicographicallyPrecedes($1.1, by: >) }
            .prefix(limit)
            .map(\.0)
    }

    /// The equipment an exercise needs that the user doesn't have. Nil if it can be done, or
    /// isn't in the library.
    func missingEquipment(for name: String, available: AvailableEquipment) -> Equipment? {
        guard let equipment = exercise(named: name)?.equipment else { return nil }
        return available[equipment] ? nil : equipment
    }

    /// Exercises that could replace the named one, best first. Nothing is known about the
    /// muscles of one the user made up, so those are matched by name instead.
    func similar(
        to name: String, available: AvailableEquipment, excluding: [String] = []
    ) -> [LibraryExercise] {
        if let exercise = exercise(named: name) {
            return substitutes(
                for: exercise, available: available, excluding: excluding, limit: Self.maxSimilar
            )
        }
        let excluded = Set(excluding.map { $0.lowercased() })
        return Array(
            search(name, available: available)
                .filter { !excluded.contains($0.name.lowercased()) }
                .prefix(Self.maxSimilar)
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
