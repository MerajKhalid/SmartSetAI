import SwiftUI
import XCTest
@testable import SmartSetAI

@MainActor
final class SplashTests: XCTestCase {
    func testShowsForPeopleButNotInUITests() {
        XCTAssertTrue(SplashView.isWanted(arguments: ["SmartSetAI"]))
        XCTAssertFalse(SplashView.isWanted(arguments: ["SmartSetAI", "-uiTesting"]))
        XCTAssertTrue(SplashView.isWanted(arguments: ["SmartSetAI", "-uiTesting", "-showSplash"]))
    }

    /// iOS shows this color before the app has started. If it's missing, the screen flashes white.
    func testTheSystemsLaunchScreenHasTheSameColor() throws {
        let screen = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any])
        let name = try XCTUnwrap(screen["UIColorName"] as? String)
        let system = try XCTUnwrap(UIColor(named: name))
        let environment = EnvironmentValues()
        XCTAssertEqual(Color(system).resolve(in: environment), Color.splashBackground.resolve(in: environment))
    }

    func testTheLineGrowsFromNothing() {
        let rect = CGRect(x: 0, y: 0, width: 330, height: 84)
        XCTAssertTrue(SwooshLine(progress: 0, thickness: 7).path(in: rect).isEmpty)
        let half = SwooshLine(progress: 0.5, thickness: 7).path(in: rect).boundingRect
        let full = SwooshLine(progress: 1, thickness: 7).path(in: rect).boundingRect
        XCTAssertLessThan(half.width, full.width)
    }
}
