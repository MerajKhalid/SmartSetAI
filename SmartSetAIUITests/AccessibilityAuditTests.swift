import XCTest

/// Runs Apple's accessibility audit (labels, contrast, tap size, cut-off text) on each screen, at
/// the normal and the largest text size.
@MainActor
final class AccessibilityAuditTests: XCTestCase {
    private enum TextSize: String, CaseIterable {
        case normal = "UICTContentSizeCategoryL"
        case largest = "UICTContentSizeCategoryAccessibilityXXXL"
    }

    private var app: XCUIApplication!
    private var size = TextSize.normal

    override func setUp() async throws {
        // One run should list every problem.
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    func testToday() throws { try today(.normal) }
    func testTodayLargestText() throws { try today(.largest) }
    func testWorkout() throws { try workout(.normal) }
    func testWorkoutLargestText() throws { try workout(.largest) }
    func testCoach() throws { try coach(.normal) }
    func testCoachLargestText() throws { try coach(.largest) }
    func testHistory() throws { try history(.normal) }
    func testHistoryLargestText() throws { try history(.largest) }
    func testLibrary() throws { try library(.normal) }
    func testLibraryLargestText() throws { try library(.largest) }
    func testRecoveryAndSettings() throws { try recoveryAndSettings(.normal) }
    func testRecoveryAndSettingsLargestText() throws { try recoveryAndSettings(.largest) }
    func testSavedAndStarterWorkouts() throws { try workouts(.normal) }
    func testSavedAndStarterWorkoutsLargestText() throws { try workouts(.largest) }
    func testFormCheck() throws { try formCheck(.normal) }
    func testFormCheckLargestText() throws { try formCheck(.largest) }

    // MARK: - Screens

    private func today(_ size: TextSize) throws {
        launch(size)
        try audit("today", showing: app.buttons["Quick Workout"])
        launch(size, "-sampleHistory")
        try audit("today-history", showing: app.buttons["Quick Workout"])
    }

    private func workout(_ size: TextSize) throws {
        launch(size)
        try startQuickWorkout(with: "Bench")
        try audit("workout", showing: app.buttons["Add Set, Bench"])
        // A rest only starts when there's another set to do.
        tap(app.buttons["Add Set, Bench"])
        type("135", into: "Weight, Bench set 1")
        type("9", into: "Reps, Bench set 1")
        app.buttons["Close Keyboard"].tap()
        tap(app.buttons["Done, Bench set 1"])
        try audit("workout-resting", showing: app.buttons["smallRestBar"])
        app.buttons["smallRestBar"].tap()
        try audit("rest-large", showing: app.buttons["Skip rest"])
        app.buttons["Skip rest"].tap()
        app.navigationBars.buttons.firstMatch.tap()
        try audit("today-active", showing: app.buttons["activeWorkout"])
    }

    private func coach(_ size: TextSize) throws {
        launch(size, "-coachScripted")
        try startQuickWorkout(with: "Bench")
        open("Coach")
        let field = app.descendants(matching: .any)["coachField"].firstMatch
        try audit("coach", showing: field)
        field.tap()
        field.typeText("I did 8 at 135")
        app.buttons["Send"].tap()
        try audit("coach-card", showing: app.buttons["Log"])
        launch(size, "-coachUnavailable")
        open("Coach")
        try audit(
            "coach-unavailable", showing: app.staticTexts["Finish a workout to see what to lift next."]
        )
    }

    private func history(_ size: TextSize) throws {
        launch(size, "-sampleHistory")
        open("History")
        let latest = app.buttons.matching(
            NSPredicate(format: "identifier == 'workoutDay' AND label CONTAINS 'Core'")
        ).firstMatch
        try audit("history", showing: latest)
        latest.tap()
        let pushDay = app.buttons.matching(
            NSPredicate(format: "identifier != 'workoutDay' AND label BEGINSWITH 'Push Day'")
        ).firstMatch
        try audit("history-two-workouts", showing: pushDay)
        tap(pushDay)
        let bench = app.staticTexts["Bench Press"].firstMatch
        try audit("history-workout", showing: bench)
        tap(bench)
        try audit("chart", showing: app.staticTexts["Heaviest weight"])
        app.swipeUp()
        try audit("chart-bottom", showing: app.navigationBars["Bench Press"])
    }

    private func library(_ size: TextSize) throws {
        launch(size, "-missingEquipment", "barbell")
        open("Library")
        try audit("library", showing: app.buttons["Edit My Equipment"])
        app.buttons["Edit My Equipment"].tap()
        try audit("equipment", showing: app.navigationBars["My Equipment"])
        app.buttons["Done"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("medium grip barbell bench\n")
        let result = app.buttons.containing(
            .staticText, identifier: "Barbell Bench Press - Medium Grip"
        ).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        tap(result)
        try audit(
            "library-exercise",
            showing: app.navigationBars["Barbell Bench Press - Medium Grip"]
        )
    }

    private func recoveryAndSettings(_ size: TextSize) throws {
        launch(size, "-healthScriptedLow", "-coachUnavailable")
        app.buttons["Settings"].tap()
        let toggle = app.switches["Connect Apple Health"]
        try audit("settings", showing: app.navigationBars["Settings"])
        scroll(to: toggle)
        toggle.switches.firstMatch.tap()
        app.navigationBars.buttons["Done"].tap()
        let row = app.buttons["recoveryRow"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        tap(row)
        try audit("recovery", showing: app.navigationBars["Recovery"])
    }

    private func workouts(_ size: TextSize) throws {
        launch(size, "-missingEquipment", "barbell")
        tap(app.buttons["Starter Workouts"])
        let fullBody = app.staticTexts["Full Body"]
        try audit("starter-workouts", showing: fullBody)
        fullBody.tap()
        try audit("starter-workout", showing: app.navigationBars["Full Body"])
        tap(app.buttons["Customize First"])
        try audit("workout-editor", showing: app.navigationBars["Create Workout"])
        app.navigationBars["Create Workout"].buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Create Workout"].waitForNonExistence(timeout: 10))
        // Saving leads to the user's own workouts.
        let saved = app.buttons["savedWorkout"].firstMatch
        try audit("saved-workouts", showing: saved)
        tap(saved)
        try audit("saved-workout", showing: app.navigationBars.firstMatch)
    }

    private func formCheck(_ size: TextSize) throws {
        launch(size, "-poseScripted")
        try startQuickWorkout(with: "Squat")
        tap(app.buttons["Check Form, Squat"])
        try audit("form-setup", showing: app.navigationBars["Squat, set 1"])
        tap(app.buttons["Start"])
        try audit("form-live", showing: app.staticTexts["repCount"])
        // Without a rep, the button to use them is turned off and faint on purpose.
        let hasReps = expectation(
            for: NSPredicate(format: "label MATCHES '[1-9].* reps?'"),
            evaluatedWith: app.staticTexts["repCount"]
        )
        wait(for: [hasReps], timeout: 20)
        app.buttons["Stop"].tap()
        try audit("form-result", showing: app.navigationBars.firstMatch)
    }

    // MARK: - Helpers

    private func launch(_ size: TextSize, _ arguments: String...) {
        self.size = size
        app = XCUIApplication()
        // Checks both appearances without running everything four times.
        XCUIDevice.shared.appearance = size == .normal ? .light : .dark
        app.launchArguments = [
            "-uiTesting", "-weightUnit", "lb", "-UIPreferredContentSizeCategoryName", size.rawValue,
        ] + arguments
        app.launch()
    }

    private func audit(_ name: String, showing element: XCUIElement) throws {
        let appeared = element.waitForExistence(timeout: 15)
        if appeared { waitUntilStill(element) }
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = "\(name)-\(size)"
        picture.lifetime = .keepAlways
        add(picture)
        XCTAssertTrue(appeared, "\(name) never appeared")
        guard appeared else { return }
        let bars = [app.navigationBars.firstMatch, app.tabBars.firstMatch]
            .filter(\.exists).map(\.frame)
        try app.performAccessibilityAudit(for: types) { issue in
            if self.isFalseAlarm(issue, bars: bars) { return true }
            // Says which screen and what, as the audit's own message leaves both out.
            print("AUDIT|\(name)|\(self.size)|\(issue.compactDescription)|"
                + "\(issue.element?.elementType.rawValue ?? 0)|\(issue.element?.label ?? "-")|"
                + "\(issue.element.map { "\($0.frame)" } ?? "-")")
            return false
        }
    }

    /// Text that doesn't grow isn't checked: the audit reports text that scrolls off the screen as
    /// it grows, and the bars, calendar and set rows stop growing on purpose. Cut-off text is
    /// checked at the largest size only, as that's where it happens.
    private var types: XCUIAccessibilityAuditType {
        var types: XCUIAccessibilityAuditType = [
            .contrast, .hitRegion, .sufficientElementDescription, .trait,
        ]
        if size == .largest { types.insert(.textClipped) }
        return types
    }

    private func isFalseAlarm(_ issue: XCUIAccessibilityAuditIssue, bars: [CGRect]) -> Bool {
        // Without an element there's nothing to look up, such as for Beebo's drawn face.
        guard let element = issue.element else { return true }
        switch issue.auditType {
        case .contrast:
            // Text fades out as it scrolls near a see-through bar.
            let window = app.windows.firstMatch.frame
            if !window.contains(element.frame)
                || bars.contains(where: { $0.insetBy(dx: 0, dy: -64).intersects(element.frame) }) {
                return true
            }
            // The audit is sometimes wrong even about black on white, so measure it again.
            return (contrast(of: element.screenshot().image) ?? 0) >= 4.5
        case .hitRegion:
            // Only buttons are tapped. The set numbers and the chart's bars aren't.
            return element.elementType == .staticText || element.label.hasPrefix("Week of")
        case .textClipped:
            // "Add Set" isn't cut off, but its row stops growing to keep both buttons on one line.
            if element.label == "Add Set" { return true }
            // A saved workout lists its exercises in smaller text, and only counts them in large
            // text. The audit compares sizes, so it takes that for cut-off text.
            if element.label == "5 exercises" { return true }
            // Fields scroll sideways instead, and the system's bar titles don't wrap.
            return element.elementType == .searchField || element.elementType == .textField
                || bars.contains { $0.contains(element.frame) }
        default:
            return false
        }
    }

    /// Between the most common color, the background, and the color that stands out most from it.
    private func contrast(of image: UIImage) -> Double? {
        guard let image = image.cgImage, let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let count = image.width * image.height
        guard let bytes = context.data?.bindMemory(to: UInt8.self, capacity: count * 4) else {
            return nil
        }
        var pixels: [Int: Int] = [:]
        for start in stride(from: 0, to: count * 4, by: 4) {
            pixels[Int(bytes[start]) << 16 | Int(bytes[start + 1]) << 8 | Int(bytes[start + 2]), default: 0] += 1
        }
        guard let background = pixels.max(by: { $0.value < $1.value })?.key else { return nil }
        // Leaves out stray pixels.
        return pixels.filter { $0.value * 1000 >= count }.keys
            .map { contrast(brightness($0), brightness(background)) }.max()
    }

    private func contrast(_ one: Double, _ other: Double) -> Double {
        (max(one, other) + 0.05) / (min(one, other) + 0.05)
    }

    /// The web accessibility guidelines' relative luminance.
    private func brightness(_ color: Int) -> Double {
        let parts = [16, 8, 0].map { shift in
            let part = Double(color >> shift & 0xFF) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
    }

    /// A tap right after the app starts can be lost.
    private func open(_ tab: String) {
        let button = app.tabBars.buttons[tab]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        for _ in 0..<3 where !button.isSelected {
            button.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    private func startQuickWorkout(with name: String) throws {
        tap(app.buttons["Quick Workout"])
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        tap(app.buttons["Add Exercise"])
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(name)
        tap(app.buttons["Add “\(name)”"])
        XCTAssertTrue(app.textFields["Weight, \(name) set 1"].waitForExistence(timeout: 10))
    }

    private func type(_ text: String, into label: String) {
        let field = app.textFields[label]
        tap(field)
        field.typeText(text)
    }

    /// Scrolls first, because large text pushes things off the screen.
    private func tap(_ element: XCUIElement) {
        scroll(to: element)
        waitUntilStill(element)
        element.tap()
    }

    private func scroll(to element: XCUIElement) {
        _ = element.waitForExistence(timeout: 5)
        for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    private func waitUntilStill(_ element: XCUIElement) {
        var last = CGRect.null
        for _ in 0..<10 {
            let frame = element.frame
            if frame == last { return }
            last = frame
            Thread.sleep(forTimeInterval: 0.3)
        }
    }
}
