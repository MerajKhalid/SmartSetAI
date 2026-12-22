import Foundation

/// The result of running every case, saved as JSON so that later runs can be compared to it.
struct EvalRun: Codable {
    struct Attempt: Codable {
        struct Turn: Codable {
            let message: String
            let reply: String
            let cards: [String]
        }

        let caseID: String
        let category: String
        let heldOut: Bool
        let passed: Bool
        let seconds: Double
        /// Nil for held-out cases, so that nobody tunes against them by accident.
        var problems: [String]?
        var tools: [String]?
        var turns: [Turn]?
    }

    let date: Date
    let commit: String
    let system: String
    let note: String
    let attempts: [Attempt]
}

/// Turns a run into a page that's easy to read.
struct EvalReport {
    let run: EvalRun
    var previous: EvalRun?

    func markdown() -> String {
        var lines = [
            "# Coach eval, \(run.date.formatted(.iso8601.year().month().day()))", "",
            "**\(rate(run.attempts)) passed**", "",
            "- What changed: \(run.note)",
            "- Commit: \(run.commit)",
            "- System: \(run.system)", "",
            "| Group | Passed | Before |", "| --- | --- | --- |",
        ]
        func row(_ name: String, _ matches: (EvalRun.Attempt) -> Bool) {
            let before = previous.map { rate($0.attempts.filter(matches)) } ?? "–"
            lines.append("| \(name) | \(rate(run.attempts.filter(matches))) | \(before) |")
        }
        row("**All**") { _ in true }
        row("Tuning cases") { !$0.heldOut }
        row("Held-out cases") { $0.heldOut }
        for category in unique(run.attempts.map(\.category)) {
            row(category.capitalized) { $0.category == category }
        }

        let open = run.attempts.filter { !$0.heldOut }
        let failing = unique(open.filter { !$0.passed }.map(\.caseID))
        lines += ["", "## Failed cases", "", "Held-out cases are left out on purpose.", ""]
        if failing.isEmpty { lines.append("None.") }
        for id in failing {
            let attempts = open.filter { $0.caseID == id }
            lines += ["### \(id) (\(rate(attempts)))", ""]
            for attempt in attempts where !attempt.passed {
                lines.append("- Problem: \((attempt.problems ?? []).joined(separator: "; "))")
                lines.append("  - Tools: \((attempt.tools ?? []).joined(separator: ", "))")
                for turn in attempt.turns ?? [] {
                    lines.append("  - User: \(oneLine(turn.message))")
                    lines.append("  - Coach: \(oneLine(turn.reply))")
                    lines += turn.cards.map { "  - Card: \(oneLine($0))" }
                }
            }
            lines.append("")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private func rate(_ attempts: [EvalRun.Attempt]) -> String {
        guard !attempts.isEmpty else { return "–" }
        let passed = attempts.filter(\.passed).count
        let percent = Int((100 * Double(passed) / Double(attempts.count)).rounded())
        return "\(percent)% (\(passed)/\(attempts.count))"
    }

    private func unique(_ values: [String]) -> [String] {
        values.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }
    }

    private func oneLine(_ text: String) -> String {
        text.replacingOccurrences(of: "\n", with: " ")
    }
}
