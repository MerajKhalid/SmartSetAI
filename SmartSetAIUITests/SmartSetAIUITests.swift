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

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testLogWorkoutThenStartItAgainWithLastWeights() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()

        // Create a workout with two exercises.
        app.buttons["New Workout"].tap()
        let name = app.textFields["workoutNameField"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.tap()
        name.typeText("Push Day")
        app.buttons["Start Workout"].tap()
        XCTAssertTrue(app.staticTexts["workoutTimer"].waitForExistence(timeout: 10))
        addExercise("Bench", in: app)

        // Fill in one set, then add a second that copies it.
        type("135", into: "Weight, Bench set 1", in: app)
        type("8", into: "Reps, Bench set 1", in: app)
        app.buttons["Close Keyboard"].tap()
        app.buttons["Done, Bench set 1"].tap()
        app.buttons["Add Set, Bench"].tap()
        let secondWeight = app.textFields["Weight, Bench set 2"]
        XCTAssertTrue(secondWeight.waitForExistence(timeout: 10))
        XCTAssertEqual(secondWeight.value as? String, "135")
        app.buttons["Done, Bench set 2"].tap()
        addExercise("Dips", in: app)
        attachScreenshot("workout", of: app)

        // Dips has a set that wasn't done, so finishing asks first.
        app.buttons["Finish"].tap()
        let alert = app.alerts["Finish workout?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["Finish"].tap()

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.buttons["workoutRow"].firstMatch.waitForExistence(timeout: 10))
        attachScreenshot("history", of: app)
        app.tabBars.buttons["Today"].tap()

        // Starting it again brings back the exercises and weights.
        app.buttons["New Workout"].tap()
        let again = app.buttons["Push Day"].firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 10))
        again.tap()
        let weight = app.textFields["Weight, Bench set 2"]
        XCTAssertTrue(weight.waitForExistence(timeout: 10))
        XCTAssertEqual(weight.value as? String, "135")
        XCTAssertFalse(app.buttons["Done, Bench set 1"].isSelected)
        attachScreenshot("again", of: app)
    }

    @MainActor
    private func addExercise(_ name: String, in app: XCUIApplication) {
        app.buttons["Add Exercise"].tap()
        let field = app.textFields["Exercise name"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(name)
        app.buttons["Add"].tap()
        XCTAssertTrue(app.buttons["Add Set, \(name)"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func type(_ text: String, into label: String, in app: XCUIApplication) {
        let field = app.textFields[label]
        field.tap()
        field.typeText(text)
    }

    @MainActor
    private func attachScreenshot(_ name: String, of app: XCUIApplication) {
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
