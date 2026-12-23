import Foundation
import SwiftData

/// Does the real work behind the coach's tools. Each one returns short text for the AI to read,
/// and may add a card for the user to see. Nothing is saved until the user confirms a card.
/// The AI often repeats the text word for word, so it's worded to make sense to the user too.
final class CoachToolbox {
    private static let maxWorkouts = 5
    private static let maxWeightKg = 1000.0
    private static let repLimits = 1...100
    /// A normal reply needs one to three. Without a limit, the AI can go in circles for minutes.
    static let maxToolCalls = 4

    private(set) var cards: [CoachCard] = []
    /// Told the name of each tool the AI calls, so evals can check that it used the right ones.
    var onToolCall: ((String) -> Void)?
    private var toolCallCount = 0
    /// Why the last set couldn't be offered for logging, in words for the user. Shown instead of
    /// the AI's reply, because the AI may claim that it was logged.
    private(set) var logProblem: String?
    /// Everything the user said in this chat, to catch numbers that the AI made up.
    private var userMessages: [String] = []
    /// True once the user has said they're hurt, until they start a new chat. The AI often gives
    /// a weight anyway when it's only asked not to, so the tools refuse.
    var isUserHurt = false
    /// Why the weight the user is about to try is too big a jump. Shown word for word, because the
    /// AI tends to soften it.
    private(set) var leapWarning: String?

    private let repository: any WorkoutRepository
    private let library: ExerciseLibrary
    private let settings: () -> CoachSettings
    private let recovery: () -> RecoveryStatus
    private let now: () -> Date
    private let locale: Locale

    init(
        repository: any WorkoutRepository, library: ExerciseLibrary = .bundled,
        settings: @escaping () -> CoachSettings = { .saved() },
        recovery: @escaping () -> RecoveryStatus = { .notConnected },
        locale: Locale = .current, now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.library = library
        self.settings = settings
        self.recovery = recovery
        self.locale = locale
        self.now = now
    }

    var unit: WeightUnit { settings().unit }

    // MARK: - Cards

    func startReply(to message: String) {
        clearCards()
        userMessages.append(message)
    }

    func startOver() {
        clearCards()
        userMessages = []
        isUserHurt = false
    }

    func clearCards() {
        cards = []
        logProblem = nil
        leapWarning = nil
        toolCallCount = 0
    }

    /// Counts a tool call. The first one too many is refused with advice, so the AI can still
    /// answer. If it carries on anyway, the reply ends.
    func countToolCall() throws {
        toolCallCount += 1
        if toolCallCount > Self.maxToolCalls + 1 { throw CoachError.other }
        if toolCallCount > Self.maxToolCalls {
            throw CoachRequestError("Stop calling tools. Answer now, without suggesting any weight.")
        }
        // If the AI went on to do something else, its reply is about that. A refused call isn't
        // something else: the AI often repeats the same one until it's stopped.
        logProblem = nil
    }

    /// Hands over the cards made since last time.
    func takeCards() -> [CoachCard] {
        defer { cards = [] }
        return cards
    }

    /// Saves what a card suggests.
    func apply(_ card: CoachCard) throws {
        switch card.content {
        case .recommendation, .recovery: break
        case .set(let set):
            try repository.logSet(
                exerciseNamed: set.exercise, weightKg: set.weightKg, reps: set.reps
            )
        case .plan(let plan):
            if let id = plan.id {
                guard let saved = try repository.savedWorkout(id: id) else {
                    throw WorkoutRepositoryError.notFound
                }
                let current = SavedWorkoutSummary(saved)
                // Applying would silently undo an edit made after the card was shown.
                guard current.exercises == plan.before, current.name == plan.name else {
                    throw CoachRequestError(
                        "\(plan.name) has changed since this was suggested. Ask the coach again."
                    )
                }
            }
            try repository.saveWorkout(id: plan.id, name: plan.name, exercises: plan.after)
        }
    }

    func missingEquipment(for exercise: String) -> Equipment? {
        library.missingEquipment(for: exercise, available: settings().available)
    }

    // MARK: - Tools

    /// - Parameter exercise: Nil or blank lists recent workouts instead.
    func workoutHistory(exercise text: String?) throws -> String {
        guard let text, !text.trimmingCharacters(in: .whitespaces).isEmpty else {
            return try recentWorkouts()
        }
        return try withExercise(text) { name in
            var lines: [String] = []
            if let entry = try activeEntry(for: name) {
                let done = entry.sortedSets.filter(\.isCompleted)
                    .map { PastSet(weightKg: $0.weightKg, reps: $0.reps) }
                if !done.isEmpty { lines.append("In progress now: \(list(done))") }
            }
            if let exercise = try loggedExercise(name) {
                let history = try repository.history(forExercise: exercise.persistentModelID)
                lines += history.workouts.prefix(Self.maxWorkouts).map {
                    "\(day($0.date)): \(list($0.sets))"
                }
            }
            guard !lines.isEmpty else { return "\(name) has never been logged." }
            return "\(name), newest first:\n" + lines.joined(separator: "\n")
        }
    }

    func progressionRecommendation(exercise text: String) throws -> String {
        try refuseIfHurt()
        return try withExercise(text) { name in
            guard let advice = try recommendation(for: name) else {
                return "\(name) is done without added weight, so there's no weight to suggest."
            }
            let unit = unit
            if let weightKg = advice.weightKg, let planned = plannedLeap(from: weightKg) {
                let warning = "That isn't safe. \(unit.format(kg: planned, locale: locale)) is far "
                    + "more than you've lifted on \(name), and a jump that big can cause an "
                    + "injury. Go up in small steps instead."
                leapWarning = warning
                throw CoachRequestError(warning)
            }
            let title = advice.title(unit: unit, locale: locale)
            let reason = advice.reasonText(unit: unit, locale: locale)
            let content = CoachCard.Content.recommendation(
                exercise: name, title: title, reason: reason
            )
            addOnce(content)
            // Only on a card. If the AI read this too, it might make up a lighter weight.
            if let advice = recovery().score?.advice { addOnce(.recovery(advice: advice)) }
            guard let title else {
                return "\(name) hasn't been logged before, so there's no weight to suggest yet. "
                    + "\(reason)."
            }
            return "\(name): \(title). Reason: \(reason)."
        }
    }

    func recoveryStatus() throws -> String {
        try refuseIfHurt()
        let status = recovery()
        guard let score = status.score else {
            return "\(status.explanation ?? status.summary) Until then, go by how you feel."
        }
        let details = score.measures.map { "\($0.title): \($0.detail)" }.joined(separator: ". ")
        let advice = score.advice ?? "You're ready to train as usual."
        return "Recovery score: \(score.value) out of 100 (\(score.level.text)). \(details). \(advice)"
    }

    func proposeSet(
        exercise text: String, weight: Double, unit: WeightUnit, reps: Int?
    ) throws -> String {
        // The AI sometimes tries to log a set when it was only asked what weight to use.
        if weight == 0 || !wasSaid(weight), !(reps.map { wasSaid(Double($0)) } ?? false) {
            throw CoachRequestError(
                "Not logged: the user didn't say they did a set. If they asked what weight to "
                    + "use, call getProgressionRecommendation."
            )
        }
        guard try repository.activeWorkout() != nil else {
            logProblem = "I can't log that yet. Start a workout in the Today tab, then tell me "
                + "again."
            throw CoachRequestError(
                "Not logged: no workout is in progress. Tell the user to start one in the Today tab."
            )
        }
        guard let reps, wasSaid(Double(reps)) else {
            logProblem = "How many reps did you do? I need that to log the set."
            throw CoachRequestError("Not logged: ask the user how many reps they did.")
        }
        guard weight == 0 || wasSaid(weight) else {
            logProblem = "What weight did you use? I need that to log the set."
            throw CoachRequestError("Not logged: ask the user what weight they used.")
        }
        let weightKg = unit.toKg(weight)
        guard weightKg.isFinite, (0...Self.maxWeightKg).contains(weightKg) else {
            throw CoachRequestError("Not logged: that weight isn't possible. Ask the user again.")
        }
        guard Self.repLimits.contains(reps) else {
            throw CoachRequestError("Not logged: reps must be 1 to 100. Ask the user again.")
        }
        return try withExercise(text) { name in
            let set = SetProposal(exercise: name, weightKg: weightKg, reps: reps)
            cards.append(CoachCard(content: .set(set)))
            return "Check the card, then tap Log to save \(name), "
                + "\(unit.format(kg: weightKg, locale: locale)) × \(reps)."
        }
    }

    func savedWorkouts() throws -> String {
        let saved = try repository.savedWorkouts().map { SavedWorkoutSummary($0) }
        guard !saved.isEmpty else { return "There are no saved workouts yet." }
        return saved.map { "\($0.name): \(list($0.exercises))" }.joined(separator: "\n")
    }

    func propose(_ workout: NewWorkout) throws -> String {
        try refuseIfHurt()
        let names = try repository.savedWorkouts().map(\.name)
        return addCard(for: try resolver().resolve(workout, existingNames: names))
    }

    func propose(_ change: WorkoutChange) throws -> String {
        let saved = try repository.savedWorkouts().map { SavedWorkoutSummary($0) }
        return addCard(for: try resolver().resolve(change, saved: saved))
    }

    // MARK: - Suggestions without the AI

    struct Suggestion: Identifiable, Equatable {
        let exercise: String
        let title: String?
        let reason: String
        var id: String { exercise }
    }

    /// The engine's advice for the exercises done most recently.
    func recentSuggestions(limit: Int = 20) throws -> [Suggestion] {
        var names: [String] = []
        for workout in try repository.workouts() {
            for entry in workout.sortedEntries {
                guard let name = entry.exercise?.name, !names.contains(name),
                      entry.sortedSets.contains(where: \.isCompleted) else { continue }
                names.append(name)
            }
        }
        let unit = unit
        return try names.prefix(limit).compactMap { name in
            try recommendation(for: name).map {
                Suggestion(
                    exercise: name, title: $0.title(unit: unit, locale: locale),
                    reason: $0.reasonText(unit: unit, locale: locale)
                )
            }
        }
    }

    /// The same advice as the workout screen if the exercise is in the workout in progress.
    func recommendation(for name: String) throws -> Recommendation? {
        let settings = settings()
        let advisor = ExerciseAdvisor(
            range: settings.range, unit: settings.unit, library: library
        )
        if let entry = try activeEntry(for: name), let session = entry.session {
            let start = advisor.startingRecommendation(
                for: name, from: try repository.history(for: entry), on: session.date
            )
            let done = entry.sortedSets.filter(\.isCompleted)
                .map { PastSet(weightKg: $0.weightKg, reps: $0.reps) }
            return advisor.engine(for: name).recommend(after: done, startingWith: start)
        }
        let history = try loggedExercise(name).map {
            try repository.history(forExercise: $0.persistentModelID)
        }
        return advisor.startingRecommendation(
            for: name, from: history ?? ExerciseHistory(), on: now()
        )
    }

    // MARK: - Helpers

    /// The AI sometimes asks twice.
    private func addOnce(_ content: CoachCard.Content) {
        guard !cards.contains(where: { $0.content == content }) else { return }
        cards.append(CoachCard(content: content))
    }

    private func refuseIfHurt() throws {
        guard isUserHurt else { return }
        throw CoachRequestError(
            "Not available, because you said you're hurt. See a doctor or physical therapist "
                + "first. Once it's better, start a new chat."
        )
    }

    /// Whether the user mentioned this number, as digits or a word. Always true when nothing was
    /// said, which only happens outside a chat.
    private func wasSaid(_ number: Double) -> Bool {
        guard !userMessages.isEmpty else { return true }
        let words = NumberFormatter()
        words.numberStyle = .spellOut
        words.locale = Locale(identifier: "en_US")
        let word = words.string(from: number as NSNumber)
        return userMessages.contains { message in
            Self.numbers(in: message).contains(number)
                || message.lowercased().split { !$0.isLetter && $0 != "-" }
                    .contains { String($0) == word }
        }
    }

    /// A weight the user is about to try that's far above the suggested one, in kilograms.
    private func plannedLeap(from suggestedKg: Double) -> Double? {
        guard let message = userMessages.last?.lowercased() else { return nil }
        let plan = /\b(?:try|trying|attempt|go for|going for|jump to|jumping to|go up to|move up to)\s+(?:for\s+)?(?<weight>\d+(?:\.\d+)?)\s*(?<unit>kg|lb)?/
        return message.matches(of: plan).compactMap { match -> Double? in
            let said = match.output.unit.flatMap { WeightUnit(rawValue: String($0)) } ?? unit
            return Double(match.output.weight).map(said.toKg)
        }
        // Light dumbbells can go up by half in one normal step, so it also has to be 10 kg more.
        .first { $0 > suggestedKg * 1.3 && $0 > suggestedKg + 10 }
    }

    private static func numbers(in text: String) -> [Double] {
        text.replacing(/(\d),(\d{3})\b/, with: { "\($0.output.1)\($0.output.2)" })
            .replacingOccurrences(of: ",", with: ".")
            .matches(of: /\d+(?:\.\d+)?/).compactMap { Double($0.output) }
    }

    private func resolver() throws -> PlanChangeResolver {
        PlanChangeResolver(
            matcher: ExerciseMatcher(library: library),
            logged: try repository.exercises().map(\.name), available: settings().available
        )
    }

    private func addCard(for plan: PlanProposal) -> String {
        // A corrected attempt replaces the earlier one.
        cards.removeAll {
            if case .plan(let old) = $0.content { return old.id == plan.id && old.name == plan.name }
            return false
        }
        cards.append(CoachCard(content: .plan(plan)))
        return "Check the preview of \(plan.name), then tap Apply to save it: \(list(plan.after))."
    }

    /// Runs `action` with the exercise's real name, or tells the AI to ask which one was meant.
    private func withExercise(
        _ text: String, _ action: (String) throws -> String
    ) throws -> String {
        let active = try repository.activeWorkout()?.sortedEntries.compactMap { $0.exercise?.name }
        let match = ExerciseMatcher(library: library).match(
            text, inWorkout: active ?? [], logged: try repository.exercises().map(\.name)
        )
        switch match {
        case .one(let name): return try action(name)
        case .several(let names):
            return "Several exercises match. Ask the user which one: "
                + names.joined(separator: ", ") + "."
        case .none: return "No exercise is called \(text). Ask the user for another name."
        }
    }

    private func loggedExercise(_ name: String) throws -> Exercise? {
        try repository.exercises().first { ExerciseMatcher.isSame($0.name, name) }
    }

    private func activeEntry(for name: String) throws -> WorkoutExercise? {
        try repository.activeWorkout()?.sortedEntries.first {
            $0.exercise.map { ExerciseMatcher.isSame($0.name, name) } ?? false
        }
    }

    private func recentWorkouts() throws -> String {
        let workouts = try repository.workouts().prefix(Self.maxWorkouts)
        guard !workouts.isEmpty else { return "No workouts have been logged yet." }
        return "Today is \(day(now())). Newest first:\n" + workouts.map { workout in
            let done = workout.sortedEntries.compactMap { entry -> PlannedExercise? in
                let count = entry.sortedSets.filter(\.isCompleted).count
                guard count > 0, let name = entry.exercise?.name else { return nil }
                return PlannedExercise(name: name, setCount: count)
            }
            return "\(day(workout.date)), \(workout.name)\(workout.isActive ? " (in progress)" : "")"
                + ": \(done.isEmpty ? "nothing done yet" : list(done))"
        }.joined(separator: "\n")
    }

    private func list(_ exercises: [PlannedExercise]) -> String {
        exercises.map { "\($0.name) (\($0.setCount) \($0.setCount == 1 ? "set" : "sets"))" }
            .joined(separator: ", ")
    }

    private func list(_ sets: [PastSet]) -> String {
        sets.map { "\(unit.format(kg: $0.weightKg, locale: locale)) × \($0.reps)" }
            .joined(separator: ", ")
    }

    private func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale).month().day().year())
    }
}
