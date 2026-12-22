import Foundation

/// Turns what someone calls an exercise, such as "squats", into the name used in the app.
struct ExerciseMatcher {
    enum Match: Equatable {
        case one(String)
        /// Best guesses first.
        case several([String])
        case none
    }

    static let maxGuesses = 5
    private static let ignoredWords: Set<String> = ["the", "my", "a", "an", "some", "exercise"]
    private static let starterNames = Set(StarterWorkout.all.flatMap(\.exercises).map(\.name))

    var library = ExerciseLibrary.bundled

    /// Looks in the workout in progress, then at what's been logged before, then in the library,
    /// so "bench" means the one the user actually does.
    func match(_ text: String, inWorkout: [String] = [], logged: [String] = []) -> Match {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let exact = (inWorkout + logged).first(where: { Self.isSame($0, trimmed) })
            ?? library.exercise(named: trimmed)?.name {
            return .one(exact)
        }
        for names in [inWorkout, logged] {
            let found = Self.names(names, matching: trimmed)
            if found.count == 1 { return .one(found[0]) }
            if !found.isEmpty { return .several(Array(found.prefix(Self.maxGuesses))) }
        }
        let found = libraryGuesses(trimmed)
        if found.count == 1 { return .one(found[0]) }
        return found.isEmpty ? .none : .several(Array(found.prefix(Self.maxGuesses)))
    }

    /// The single best match, for workout plans, which the user checks before saving.
    func best(_ text: String, logged: [String], available: AvailableEquipment) -> String? {
        switch match(text, logged: logged) {
        case .one(let name): return name
        case .none: return nil
        case .several:
            let guesses = Self.names(logged, matching: text) + libraryGuesses(text)
            return guesses.first {
                library.missingEquipment(for: $0, available: available) == nil
            } ?? guesses.first
        }
    }

    /// Well-known exercises first, then the shortest names, which are the plainest versions.
    private func libraryGuesses(_ text: String) -> [String] {
        Self.names(library.exercises.map(\.name), matching: text).sorted {
            let first = Self.starterNames.contains($0), second = Self.starterNames.contains($1)
            return first == second ? $0.count < $1.count : first
        }
    }

    static func isSame(_ first: String, _ second: String) -> Bool {
        first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    private static func names(_ names: [String], matching text: String) -> [String] {
        let words = key(text).split(separator: " ").map(String.init)
            .filter { !ignoredWords.contains($0) }
            // "squats" should find "Squat", and "rows" should find "Row".
            .map { $0.count > 2 && $0.hasSuffix("s") ? String($0.dropLast()) : $0 }
        guard !words.isEmpty else { return [] }
        return names.filter { name in
            // Without spaces, so "pull ups" finds "Pullups".
            let squashed = key(name).replacingOccurrences(of: " ", with: "")
            return words.allSatisfy(squashed.contains)
        }
    }

    /// Lowercase words, with punctuation such as hyphens turned into spaces.
    private static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }
}
