//
//  SmartSetAIUITests.swift
//  SmartSetAIUITests
//
//  Created by Meraj Khalid on 12/21/26.
//

import XCTest

final class SmartSetAIUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false
        // The launch tests rotate the simulator, and it stays that way for the next test.
        MainActor.assumeIsolated { XCUIDevice.shared.orientation = .portrait }

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testCreateWorkoutThenDoItTwice() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()

        // Create and save a workout with two exercises.
        app.buttons["Create Workout"].tap()
        let name = app.textFields["workoutNameField"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        name.tap()
        name.typeText("Push Day")
        addExercise("Bench", in: app)
        addExercise("Dips", in: app)
        attachScreenshot("create")
        app.buttons["Save"].tap()

        // Start it. The first time, the sets are blank.
        startSavedWorkout(in: app)
        XCTAssertTrue(app.staticTexts["workoutTimer"].waitForExistence(timeout: 10))
        type("135", into: "Weight, Bench set 1", in: app)
        type("8", into: "Reps, Bench set 1", in: app)
        app.buttons["Close Keyboard"].tap()
        app.buttons["Done, Bench set 1"].tap()
        attachScreenshot("workout")

        // Some sets weren't done, so finishing asks first.
        app.buttons["Finish"].tap()
        let alert = app.alerts["Finish workout?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["Finish"].tap()
        XCTAssertTrue(app.buttons["Quick Workout"].waitForExistence(timeout: 10))
        attachScreenshot("today")

        // A past workout can be opened but not started again.
        app.tabBars.buttons["History"].tap()
        let past = app.buttons["workoutDay"].firstMatch
        XCTAssertTrue(past.waitForExistence(timeout: 10))
        past.tap()
        XCTAssertTrue(app.textFields["Weight, Bench set 1"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Start Workout"].exists)
        app.tabBars.buttons["Today"].tap()

        // Starting the saved one again fills in the last weight.
        startSavedWorkout(in: app)
        let weight = app.textFields["Weight, Bench set 1"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 10))
        XCTAssertEqual(weight.value as? String, "135")
        XCTAssertFalse(app.buttons["Done, Bench set 1"].isSelected)
        attachScreenshot("again")

        // 8 reps is inside the default range of 6 to 8, so the weight stays.
        XCTAssertTrue(app.staticTexts["Stay at 135 lb"].exists)
        let use = app.buttons["Use suggestion, Bench"]
        XCTAssertFalse(use.exists)

        // Doing 9 suggests a heavier next set, and using it leaves the reps alone.
        let reps = app.textFields["Reps, Bench set 1"]
        type(XCUIKeyboardKey.delete.rawValue + "9", into: "Reps, Bench set 1", in: app)
        XCTAssertEqual(reps.value as? String, "9")
        app.buttons["Close Keyboard"].tap()
        app.buttons["Done, Bench set 1"].tap()
        XCTAssertTrue(app.staticTexts["Next set: use 140 lb"].waitForExistence(timeout: 10))
        attachScreenshot("next-set")
        use.tap()
        XCTAssertTrue(use.waitForNonExistence(timeout: 10))
        XCTAssertEqual(app.textFields["Weight, Bench set 1"].value as? String, "135")
        XCTAssertEqual(app.textFields["Weight, Bench set 2"].value as? String, "140")
        XCTAssertEqual(app.textFields["Reps, Bench set 2"].value as? String, "8")
        attachScreenshot("suggestion-used")

        // Suggestions can be turned off.
        app.navigationBars["Push Day"].buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        let toggle = app.switches["Suggest weights"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        attachScreenshot("settings")
        // Only the switch at the end of the row responds to taps.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "0")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["activeWorkout"].waitForExistence(timeout: 10))
        app.buttons["activeWorkout"].tap()
        XCTAssertTrue(app.textFields["Weight, Bench set 1"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Next set: use 140 lb"].exists)
    }

    @MainActor
    func testMissingEquipmentSuggestsSubstitutes() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()
        let barbellBench = "Barbell Bench Press - Medium Grip"

        // Say there's no barbell.
        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["Edit My Equipment"].waitForExistence(timeout: 10))
        attachScreenshot("library")
        app.buttons["Edit My Equipment"].tap()
        let barbell = app.buttons["Barbell"]
        XCTAssertTrue(barbell.waitForExistence(timeout: 10))
        XCTAssertTrue(barbell.isSelected)
        app.buttons["Deselect All"].tap()
        XCTAssertFalse(barbell.isSelected)
        XCTAssertFalse(app.buttons["Dumbbells"].isSelected)
        app.buttons["Select All"].tap()
        barbell.tap()
        XCTAssertFalse(barbell.isSelected)
        XCTAssertTrue(app.buttons["Dumbbells"].isSelected)
        attachScreenshot("equipment")
        app.buttons["Done"].tap()

        // The library explains what's missing and what to do instead.
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("medium grip barbell bench")
        let result = app.buttons.containing(.staticText, identifier: barbellBench).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        attachScreenshot("search")
        result.tap()
        XCTAssertTrue(app.staticTexts["Dumbbell Bench Press"].waitForExistence(timeout: 10))
        attachScreenshot("library-exercise")

        // Adding it to a workout warns first, and it can still be swapped afterwards.
        app.tabBars.buttons["Today"].tap()
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(barbellBench)
        attachScreenshot("add-exercise")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", barbellBench))
            .firstMatch.tap()
        XCTAssertTrue(app.buttons["Add Anyway"].waitForExistence(timeout: 10))
        attachScreenshot("warning")
        app.buttons["Add Anyway"].tap()
        let swap = app.buttons["Swap \(barbellBench)"]
        XCTAssertTrue(swap.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Needs barbell"].exists)
        swap.tap()
        XCTAssertTrue(app.buttons["Find Similar"].waitForExistence(timeout: 10))
        attachScreenshot("swap-menu")
        app.buttons["Find Similar"].tap()
        let option = app.staticTexts["Dumbbell Bench Press"]
        XCTAssertTrue(option.waitForExistence(timeout: 10))
        attachScreenshot("swap-similar")
        option.tap()
        XCTAssertTrue(app.textFields["Weight, Dumbbell Bench Press set 1"]
            .waitForExistence(timeout: 10))
        XCTAssertFalse(swap.exists)
        attachScreenshot("swapped")
    }

    @MainActor
    func testHiddenResultsOfferAlternatives() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()

        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["Edit My Equipment"].waitForExistence(timeout: 10))
        app.buttons["Edit My Equipment"].tap()
        XCTAssertTrue(app.buttons["Barbell"].waitForExistence(timeout: 10))
        app.buttons["Barbell"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["My Equipment"].waitForNonExistence(timeout: 10))

        // In the library, an alternative opens its own page.
        turnOnOnlyMyEquipment(in: app)
        searchForHiddenSquat(in: app)
        attachScreenshot("hidden-library")
        app.staticTexts["Dumbbell Squat"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Dumbbell Squat"].waitForExistence(timeout: 10))

        // When adding an exercise, an alternative is added to the workout.
        app.tabBars.buttons["Today"].tap()
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.staticTexts["Filters"].waitForExistence(timeout: 10))
        app.staticTexts["Filters"].tap()
        turnOnOnlyMyEquipment(in: app)
        XCTAssertTrue(app.staticTexts["Filters (1 on)"].waitForExistence(timeout: 10))
        app.staticTexts["Filters (1 on)"].tap()
        searchForHiddenSquat(in: app)
        attachScreenshot("hidden-add")
        app.staticTexts["Dumbbell Squat"].firstMatch.tap()
        XCTAssertTrue(app.textFields["Weight, Dumbbell Squat set 1"]
            .waitForExistence(timeout: 10))
    }

    @MainActor
    func testFiltersLastUntilTheWorkoutIsClosed() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()
        let addScreen = app.navigationBars["Add Exercise"]

        app.buttons["Create Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.staticTexts["Filters"].waitForExistence(timeout: 10))
        app.staticTexts["Filters"].tap()
        turnOnOnlyMyEquipment(in: app)
        addScreen.buttons["Cancel"].tap()

        // Still on for the next exercise in the same workout.
        XCTAssertTrue(addScreen.waitForNonExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.staticTexts["Filters (1 on)"].waitForExistence(timeout: 10))
        attachScreenshot("filters-kept")
        addScreen.buttons["Cancel"].tap()
        XCTAssertTrue(addScreen.waitForNonExistence(timeout: 10))
        let editor = app.navigationBars["Create Workout"]
        editor.buttons["Cancel"].tap()

        // Off again for a new workout.
        XCTAssertTrue(editor.waitForNonExistence(timeout: 10))
        app.buttons["Create Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        XCTAssertTrue(app.staticTexts["Filters"].waitForExistence(timeout: 10))
        attachScreenshot("filters-reset")
    }

    @MainActor
    func testStarterWorkout() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb", "-missingEquipment", "barbell"]
        app.launch()
        attachScreenshot("starter-today")
        app.buttons["Starter Workouts"].tap()

        // Exercises that can't be done are marked.
        let fullBody = app.staticTexts["Full Body"]
        XCTAssertTrue(fullBody.waitForExistence(timeout: 10))
        attachScreenshot("starter-list")
        fullBody.tap()
        XCTAssertTrue(app.staticTexts["Needs barbell"].firstMatch.waitForExistence(timeout: 10))
        attachScreenshot("starter-detail")

        // Customizing can swap an exercise with one the user makes up.
        app.buttons["Customize First"].tap()
        let swap = app.buttons["Swap Barbell Squat"]
        XCTAssertTrue(swap.waitForExistence(timeout: 10))
        attachScreenshot("swap-editor")
        swap.tap()
        XCTAssertTrue(app.buttons["Browse All"].waitForExistence(timeout: 10))
        app.buttons["Browse All"].tap()
        XCTAssertTrue(app.navigationBars["Swap Exercise"].waitForExistence(timeout: 10))
        attachScreenshot("swap-browse")
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("My Squat")
        app.buttons["Use “My Squat”"].tap()
        XCTAssertTrue(app.buttons["Swap My Squat"].waitForExistence(timeout: 10))
        app.navigationBars["Create Workout"].buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["Create Workout"].waitForNonExistence(timeout: 10))
        app.navigationBars["Full Body"].buttons.firstMatch.tap()

        // A body weight set needs only reps.
        XCTAssertTrue(app.staticTexts["Body Weight Only"].waitForExistence(timeout: 10))
        app.staticTexts["Body Weight Only"].tap()
        XCTAssertTrue(app.buttons["Start Workout"].waitForExistence(timeout: 10))
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.textFields["Reps, Pushups set 1"].waitForExistence(timeout: 10))
        type("12", into: "Reps, Pushups set 1", in: app)
        app.buttons["Close Keyboard"].tap()
        app.buttons["Done, Pushups set 1"].tap()
        XCTAssertTrue(app.buttons["Done, Pushups set 1"].isSelected)
        attachScreenshot("starter-workout")
        app.buttons["Finish"].tap()
        let alert = app.alerts["Finish workout?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["Finish"].tap()

        // It's now one of the user's saved workouts.
        XCTAssertTrue(app.buttons["savedWorkoutsFolder"].waitForExistence(timeout: 10))
        app.buttons["savedWorkoutsFolder"].tap()
        XCTAssertTrue(app.buttons["savedWorkout"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testCoachLogsASetOnceConfirmed() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-coachScripted", "-weightUnit", "lb"]
        app.launch()

        // "Bench" is made up, so it has to be in the workout for the coach to know it.
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        addExercise("Bench", in: app)

        app.tabBars.buttons["Coach"].tap()
        XCTAssertTrue(app.buttons["Make me a dumbbell leg workout"].waitForExistence(timeout: 10))
        attachScreenshot("coach-empty")
        let field = app.descendants(matching: .any)["coachField"].firstMatch
        field.tap()
        field.typeText("I did 8 at 135")
        attachScreenshot("coach-keyboard")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS 'let me think'")
        ).firstMatch.waitForExistence(timeout: 10))
        attachScreenshot("coach-thinking")
        let answer = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Beebo: Does this'")
        ).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 10))
        attachScreenshot("coach-typing")
        let log = app.buttons["Log"]
        XCTAssertTrue(log.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["135 lb × 8"].exists)
        waitUntilStill(log)
        attachScreenshot("coach-card")
        log.tap()
        XCTAssertTrue(log.waitForNonExistence(timeout: 10))
        attachScreenshot("coach-logged")

        // The workout, still open in the other tab, shows the set.
        app.tabBars.buttons["Today"].tap()
        let weight = app.textFields["Weight, Bench set 1"]
        XCTAssertTrue(weight.waitForExistence(timeout: 10))
        XCTAssertEqual(weight.value as? String, "135")
        XCTAssertTrue(app.buttons["Done, Bench set 1"].isSelected)
    }

    @MainActor
    func testCoachAnswersPainWithSafetyAdvice() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-coachScripted", "-weightUnit", "lb"]
        app.launch()
        app.tabBars.buttons["Coach"].tap()
        let field = app.descendants(matching: .any)["coachField"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("My shoulder hurts, what should I bench?")
        app.buttons["Send"].tap()
        let reply = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS 'see a doctor or physical therapist'")
        ).firstMatch
        XCTAssertTrue(reply.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Log"].exists)
        attachScreenshot("coach-safety")
    }

    @MainActor
    func testCoachWithoutAIShowsWhy() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-coachUnavailable"]
        app.launch()
        app.tabBars.buttons["Coach"].tap()
        XCTAssertTrue(app.staticTexts["Finish a workout to see what to lift next."]
            .waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Send"].exists)
        attachScreenshot("coach-unavailable")
    }

    @MainActor
    func testLowRecoveryOnlyGivesAdvice() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-healthScriptedLow", "-coachUnavailable", "-weightUnit", "lb",
        ]
        app.launch()

        // Nothing about recovery is shown until it's connected.
        XCTAssertTrue(app.buttons["Quick Workout"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["recoveryRow"].exists)
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        addExercise("Bench", in: app)
        let advice = app.descendants(matching: .any)["recoveryAdvice"].firstMatch
        XCTAssertFalse(advice.exists)
        app.navigationBars["Quick Workout"].buttons.firstMatch.tap()

        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        let toggle = app.switches["Connect Apple Health"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        waitUntilStill(toggle)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "1")
        attachScreenshot("recovery-settings")
        app.buttons["Done"].tap()

        let row = app.buttons["recoveryRow"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        waitUntilStill(row)
        attachScreenshot("recovery-today")
        row.tap()
        XCTAssertTrue(app.staticTexts["Based on"].waitForExistence(timeout: 10))
        attachScreenshot("recovery-details")
        app.navigationBars["Recovery"].buttons.firstMatch.tap()

        // The workout shows the advice without a button, and suggestions work as always.
        XCTAssertTrue(app.buttons["activeWorkout"].waitForExistence(timeout: 10))
        app.buttons["activeWorkout"].tap()
        XCTAssertTrue(advice.waitForExistence(timeout: 10))
        app.buttons["Add Set, Bench"].tap()
        type("135", into: "Weight, Bench set 1", in: app)
        type("9", into: "Reps, Bench set 1", in: app)
        app.buttons["Close Keyboard"].tap()
        app.buttons["Done, Bench set 1"].tap()
        XCTAssertTrue(app.staticTexts["Next set: use 140 lb"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Use'")
        ).count, 1)
        attachScreenshot("recovery-workout")
        app.buttons["Use suggestion, Bench"].tap()
        XCTAssertEqual(app.textFields["Weight, Bench set 2"].value as? String, "140")

        app.tabBars.buttons["Coach"].tap()
        XCTAssertTrue(app.staticTexts["Next weights"].waitForExistence(timeout: 10))
        attachScreenshot("recovery-coach")
    }

    @MainActor
    func testFormCheckFillsInRepsOnly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-poseScripted", "-weightUnit", "lb"]
        app.launch()

        XCTAssertTrue(app.buttons["Quick Workout"].waitForExistence(timeout: 10))
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        addExercise("Squat", in: app)
        let check = app.buttons["Check Form, Squat"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        waitUntilStill(check)
        check.tap()
        let start = app.buttons["Start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        waitUntilStill(start)
        attachScreenshot("form-setup")
        start.tap()

        let count = app.staticTexts["repCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let hasReps = expectation(
            for: NSPredicate(format: "label MATCHES '[1-9].* reps?'"), evaluatedWith: count
        )
        wait(for: [hasReps], timeout: 20)
        attachScreenshot("form-live")
        app.buttons["Stop"].tap()
        let use = app.buttons["Use for Set 1"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        attachScreenshot("form-result")
        use.tap()

        let reps = app.textFields["Reps, Squat set 1"]
        XCTAssertTrue(reps.waitForExistence(timeout: 10))
        let isFilled = expectation(
            for: NSPredicate(format: "value MATCHES '[1-9][0-9]*'"), evaluatedWith: reps
        )
        wait(for: [isFilled], timeout: 10)
        XCTAssertFalse(app.buttons["Done, Squat set 1"].isSelected)
        XCTAssertTrue(app.staticTexts["Form 100"].exists)
        attachScreenshot("form-used")
    }

    @MainActor
    func testRecordBodyPositions() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-poseScripted"]
        app.launch()

        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        let link = app.buttons["Record Body Positions"]
        XCTAssertTrue(link.waitForExistence(timeout: 10))
        waitUntilStill(link)
        link.tap()
        let record = app.buttons["Record"]
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        waitUntilStill(record)
        XCTAssertTrue(record.isEnabled)
        record.tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 10))
        attachScreenshot("recorder-live")
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Export Body Positions"].waitForExistence(timeout: 10))
        attachScreenshot("recorder-finished")
    }

    @MainActor
    func testRestTimer() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        addExercise("Bench", in: app)
        for _ in 1...3 { app.buttons["Add Set, Bench"].tap() }
        for number in 1...3 {
            type("135", into: "Weight, Bench set \(number)", in: app)
            type("8", into: "Reps, Bench set \(number)", in: app)
            // It would cover the last set.
            app.buttons["Close Keyboard"].tap()
        }

        // Marking a set done starts it as a slim bar. Tapped, it can be changed and skipped.
        app.buttons["Done, Bench set 1"].tap()
        let countdown = app.staticTexts["restCountdown"]
        XCTAssertTrue(countdown.waitForExistence(timeout: 10))
        XCTAssertTrue(countdown.label.hasPrefix("1:"), countdown.label)
        let skip = app.buttons["Skip rest"]
        let small = app.buttons["smallRestBar"]
        XCTAssertTrue(small.exists)
        XCTAssertFalse(skip.exists)
        waitUntilStill(small)
        attachScreenshot("rest-small")
        small.tap()
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        for _ in 1...3 { app.buttons["Lengthen rest by 15 seconds"].tap() }
        XCTAssertTrue(countdown.label.hasPrefix("2:"), countdown.label)
        XCTAssertTrue(skip.exists, "Changing the length made it small")
        attachScreenshot("rest")

        // Slides down to a slim bar and back up. Starts on a button, which mustn't be pressed.
        let onSkip = skip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        onSkip.press(forDuration: 0.05, thenDragTo: onSkip.withOffset(CGVector(dx: 0, dy: 90)))
        XCTAssertTrue(small.waitForExistence(timeout: 5))
        XCTAssertFalse(skip.exists)
        waitUntilStill(small)
        let onSmall = small.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        onSmall.press(forDuration: 0.05, thenDragTo: onSmall.withOffset(CGVector(dx: 0, dy: -120)))
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        // The handle can be tapped instead.
        app.buttons["Make rest timer smaller"].tap()
        XCTAssertTrue(small.waitForExistence(timeout: 5))
        small.tap()
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        // The next set's rest starts small again, even while this one is still running.
        app.buttons["Done, Bench set 2"].tap()
        XCTAssertTrue(small.waitForExistence(timeout: 5))
        XCTAssertFalse(skip.exists)
        small.tap()
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        XCTAssertTrue(countdown.waitForNonExistence(timeout: 5))

        // Turned off in Settings, it stays away.
        app.navigationBars.buttons["Today"].tap()
        app.buttons["Settings"].tap()
        let toggle = app.switches["Rest timer"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        toggle.switches.firstMatch.tap()
        attachScreenshot("rest settings")
        app.navigationBars.buttons["Done"].tap()
        app.buttons["activeWorkout"].tap()
        XCTAssertTrue(app.buttons["Done, Bench set 3"].waitForExistence(timeout: 10))
        app.buttons["Done, Bench set 3"].tap()
        XCTAssertFalse(countdown.waitForExistence(timeout: 2))
    }

    @MainActor
    func testDoneAsksForMissingRepsThenMarksTheSet() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()
        app.buttons["Quick Workout"].tap()
        XCTAssertTrue(app.buttons["Add Exercise"].waitForExistence(timeout: 10))
        app.buttons["Add Exercise"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Bodyweight Squat")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bodyweight Squat'"))
            .firstMatch.tap()
        attachScreenshot("squat-new")

        // Done opens the keyboard where a number is missing.
        let done = app.buttons["Done, Bodyweight Squat set 1"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(done.isSelected)
        attachScreenshot("squat-missing")
        app.typeText("15")
        XCTAssertEqual(
            app.textFields["Reps, Bodyweight Squat set 1"].value as? String, "15"
        )
        done.tap()
        let isMarked = expectation(
            for: NSPredicate(format: "isSelected == true"), evaluatedWith: done
        )
        wait(for: [isMarked], timeout: 10)
        app.buttons["Add Set, Bodyweight Squat"].tap()
        attachScreenshot("squat-done")

        // Today shows what's next, and only opens the workout.
        app.navigationBars.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["activeWorkout"].waitForExistence(timeout: 10))
        attachScreenshot("today-active")
        app.buttons["activeWorkout"].tap()
        XCTAssertTrue(done.waitForExistence(timeout: 10))
    }

    @MainActor
    func testHistoryAndCharts() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-sampleHistory", "-weightUnit", "lb"]
        app.launch()
        app.tabBars.buttons["History"].tap()
        // Yesterday had two workouts, so it asks which one.
        let latest = app.buttons.matching(
            NSPredicate(format: "identifier == 'workoutDay' AND label CONTAINS 'Core'")
        ).firstMatch
        XCTAssertTrue(latest.waitForExistence(timeout: 10))
        attachScreenshot("history")
        app.buttons["Year"].tap()
        let lastYear = String(Calendar.current.component(.year, from: .now) - 1)
        XCTAssertTrue(app.buttons[lastYear].waitForExistence(timeout: 10))
        attachScreenshot("history-years")
        app.buttons[lastYear].tap()
        let old = app.buttons["workoutDay"].firstMatch
        XCTAssertTrue(latest.waitForNonExistence(timeout: 10))
        XCTAssertTrue(old.waitForExistence(timeout: 10))
        attachScreenshot("history-last-year")
        // A day with one workout opens it directly.
        old.tap()
        XCTAssertTrue(app.staticTexts["Deadlift"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(old.waitForExistence(timeout: 10))
        waitUntilStill(old)
        app.buttons["Year"].tap()
        app.buttons[String(Calendar.current.component(.year, from: .now))].tap()
        XCTAssertTrue(latest.waitForExistence(timeout: 10))
        waitUntilStill(latest)
        latest.tap()
        let pushDay = app.buttons.matching(
            NSPredicate(format: "identifier != 'workoutDay' AND label BEGINSWITH 'Push Day'")
        ).firstMatch
        XCTAssertTrue(pushDay.waitForExistence(timeout: 10))
        attachScreenshot("history-two-workouts")
        pushDay.tap()

        // The latest is a Push Day, whose bench press has a weight and pushups don't.
        let bench = app.staticTexts["Bench Press"].firstMatch
        XCTAssertTrue(bench.waitForExistence(timeout: 10))
        waitUntilStill(bench)
        attachScreenshot("history-workout")
        bench.tap()
        XCTAssertTrue(app.staticTexts["Heaviest weight"].waitForExistence(timeout: 10))
        waitUntilStill(app.staticTexts["Heaviest weight"])
        attachScreenshot("chart")
        app.buttons["3 months"].tap()
        attachScreenshot("chart-3-months")
        app.swipeUp()
        attachScreenshot("chart-sets")
        app.navigationBars["Bench Press"].buttons.firstMatch.tap()

        let pushups = app.staticTexts["Pushups"].firstMatch
        XCTAssertTrue(pushups.waitForExistence(timeout: 10))
        waitUntilStill(app.staticTexts["Bench Press"].firstMatch)
        for _ in 1...3 where !pushups.isHittable { app.swipeUp() }
        waitUntilStill(pushups)
        pushups.tap()
        XCTAssertTrue(app.staticTexts["Most reps in a set"].waitForExistence(timeout: 10))
        waitUntilStill(app.staticTexts["Most reps in a set"])
        attachScreenshot("chart-reps")
    }

    @MainActor
    func testTheSplashScreenLeavesByItself() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-showSplash", "-weightUnit", "lb"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["splash"].waitForNonExistence(timeout: 10))
        // The app underneath answers taps again. The first can still land on the fading splash.
        let history = app.tabBars.buttons["History"]
        for _ in 0..<3 where !history.isSelected {
            history.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCTAssertTrue(app.staticTexts["History"].waitForExistence(timeout: 10))
        attachScreenshot("after-splash")
    }

    @MainActor
    func testOneTapSwitchesTheWeightUnit() throws {
        let app = XCUIApplication()
        // No -weightUnit, as a launch argument would override the change.
        app.launchArguments = ["-uiTesting"]
        app.launch()
        let button = app.buttons["Weight unit"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        let before = try XCTUnwrap(button.value as? String)
        for _ in 1...4 {
            let old = try XCTUnwrap(button.value as? String)
            button.tap()
            let changed = expectation(
                for: NSPredicate(format: "value != %@", old), evaluatedWith: button
            )
            wait(for: [changed], timeout: 5)
        }
        // An even number of taps leaves the simulator as it was.
        XCTAssertEqual(button.value as? String, before)
    }

    @MainActor
    private func turnOnOnlyMyEquipment(in app: XCUIApplication) {
        let toggle = app.switches["Only my equipment"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        waitUntilStill(toggle)
        // The row is wide, and only the switch at its end responds to taps.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let isOn = expectation(for: NSPredicate(format: "value == '1'"), evaluatedWith: toggle)
        wait(for: [isOn], timeout: 5)
    }

    /// Searches, closes the keyboard, and opens the hidden exercise's alternatives.
    @MainActor
    private func searchForHiddenSquat(in app: XCUIApplication) {
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("barbell squat\n")
        XCTAssertTrue(app.staticTexts["Hidden results"].waitForExistence(timeout: 10))
        waitUntilStill(app.staticTexts["Barbell Squat"].firstMatch)
        app.staticTexts["Barbell Squat"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Dumbbell Squat"].waitForExistence(timeout: 10))
        waitUntilStill(app.staticTexts["Dumbbell Squat"].firstMatch)
    }

    /// Taps can be lost while a sheet is closing or a list is sliding open.
    @MainActor
    private func waitUntilStill(_ element: XCUIElement) {
        var last = CGRect.null
        for _ in 0..<20 {
            let frame = element.frame
            if element.isHittable && frame == last { return }
            last = frame
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTFail("\(element) kept moving or stayed covered")
    }

    @MainActor
    private func startSavedWorkout(in app: XCUIApplication) {
        let folder = app.buttons["savedWorkoutsFolder"]
        XCTAssertTrue(folder.waitForExistence(timeout: 10))
        folder.tap()
        let saved = app.buttons["savedWorkout"].firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 10))
        saved.tap()
        let start = app.buttons["Start Workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        attachScreenshot("saved")
        start.tap()
    }

    @MainActor
    private func addExercise(_ name: String, in app: XCUIApplication) {
        app.buttons["Add Exercise"].tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(name)
        app.buttons["Add “\(name)”"].tap()
        XCTAssertTrue(app.steppers.containing(.staticText, identifier: name).firstMatch
            .waitForExistence(timeout: 10) || app.staticTexts[name].exists)
    }

    @MainActor
    private func type(_ text: String, into label: String, in app: XCUIApplication) {
        let field = app.textFields[label]
        field.tap()
        field.typeText(text)
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
