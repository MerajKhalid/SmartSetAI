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
    func testLogSetThenSeeItInHistoryAndDeleteIt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-weightUnit", "lb"]
        app.launch()

        app.buttons["Add Set"].tap()
        let name = app.textFields["Exercise name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        name.tap()
        name.typeText("Squat")
        app.textFields["weightField"].tap()
        app.textFields["weightField"].typeText("135")
        app.textFields["repsField"].tap()
        app.textFields["repsField"].typeText("5")
        app.buttons["Save"].tap()

        let row = app.staticTexts["135 lb × 5"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))

        app.tabBars.buttons["History"].tap()
        let session = app.buttons["sessionRow"].firstMatch
        XCTAssertTrue(session.waitForExistence(timeout: 5))
        session.tap()
        let exercise = app.buttons["Squat"].firstMatch
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        exercise.tap()
        XCTAssertTrue(app.staticTexts["Heaviest weight"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Today"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["No sets yet"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
