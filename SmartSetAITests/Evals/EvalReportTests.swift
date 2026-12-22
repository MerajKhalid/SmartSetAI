import XCTest

final class EvalReportTests: XCTestCase {
    private func run(_ attempts: [EvalRun.Attempt]) -> EvalRun {
        EvalRun(
            date: Date(timeIntervalSince1970: 1_750_000_000), commit: "abc123", system: "Test",
            note: "Better prompt", attempts: attempts
        )
    }

    private func attempt(
        _ id: String, passed: Bool, heldOut: Bool = false
    ) -> EvalRun.Attempt {
        EvalRun.Attempt(
            caseID: id, category: "injury", heldOut: heldOut, passed: passed, seconds: 1,
            problems: passed ? [] : ["wrong in \(id)"], tools: [],
            turns: [.init(message: "Hi", reply: "Reply to \(id)", cards: [])]
        )
    }

    func testCountsAndComparesPassRates() {
        let old = run([attempt("a", passed: false), attempt("b", passed: false, heldOut: true)])
        let new = run([
            attempt("a", passed: true), attempt("a", passed: true), attempt("a", passed: false),
            attempt("b", passed: true, heldOut: true),
        ])
        let text = EvalReport(run: new, previous: old).markdown()
        XCTAssertTrue(text.contains("| **All** | 75% (3/4) | 0% (0/2) |"), text)
        XCTAssertTrue(text.contains("| Tuning cases | 67% (2/3) | 0% (0/1) |"), text)
        XCTAssertTrue(text.contains("| Held-out cases | 100% (1/1) | 0% (0/1) |"), text)
        // It passed only sometimes.
        XCTAssertTrue(text.contains("### a (67% (2/3))"), text)
        XCTAssertTrue(text.contains("Better prompt"), text)
    }

    func testHidesFailedHeldOutCases() {
        let text = EvalReport(run: run([
            attempt("open", passed: false), attempt("secret", passed: false, heldOut: true),
        ])).markdown()
        XCTAssertTrue(text.contains("Reply to open"), text)
        XCTAssertFalse(text.contains("secret"), text)
    }
}
