import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
final class WidgetTests: XCTestCase {
    private var repository: SwiftDataWorkoutRepository!
    private var url: URL!
    private var reloads = 0
    private let day = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        reloads = 0
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: url)
    }

    func testListsTheFourWorkoutsNotDoneForLongest() throws {
        var ids: [String: PersistentIdentifier] = [:]
        for name in ["A", "B", "C", "D", "E"] {
            ids[name] = try repository.createSaved(name, [("Squat", 1)])
        }
        for (days, name) in ["B", "A", "D", "B"].enumerated() {
            try repository.logWorkout(
                from: ids[name], at: day.addingTimeInterval(Double(days) * 86_400),
                [("Squat", [(60, 5)])]
            )
        }
        let content = try WidgetUpdater.content(from: repository)
        XCTAssertEqual(content.saved.map(\.name), ["C", "E", "A", "D"])
        XCTAssertNil(content.activeName)
    }

    func testShowsTheWorkoutInProgress() throws {
        XCTAssertEqual(try WidgetUpdater.content(from: repository), .empty)
        _ = try repository.startWorkout(fromSaved: nil, at: day)
        let content = try WidgetUpdater.content(from: repository)
        XCTAssertEqual(content.activeName, "Quick Workout")
        XCTAssertEqual(content.activeSince, day)
    }

    func testReadsTheFileOfAnOlderVersionOfTheApp() throws {
        try Data(#"{"activeName":"Legs","saved":[]}"#.utf8).write(to: url)
        XCTAssertEqual(WidgetContent.load(from: url), WidgetContent(activeName: "Legs"))
    }

    func testRefreshesOnlyWhenSomethingChanged() throws {
        let updater = WidgetUpdater(url: url) { [unowned self] in reloads += 1 }
        try updater.update(from: repository)
        try updater.update(from: repository)
        XCTAssertEqual(reloads, 1)

        try repository.createSaved("Legs", [("Squat", 1)])
        try updater.update(from: repository)
        XCTAssertEqual(reloads, 2)
        XCTAssertEqual(WidgetContent.load(from: url)?.saved.map(\.name), ["Legs"])
    }

    func testLinksSurviveBeingSentAndReadBack() {
        for link in [AppLink.choose, .continueWorkout, .start(savedWorkout: "a+b/c=&d")] {
            XCTAssertEqual(AppLink(url: link.url), link)
        }
        XCTAssertNil(AppLink(url: URL(string: "https://start?id=1")!))
        XCTAssertNil(AppLink(url: URL(string: "smartsetai://start")!))
    }

    func testTappingAWorkoutStartsIt() throws {
        try repository.createSaved("Legs", [("Squat", 2)])
        let id = try WidgetUpdater.content(from: repository).saved[0].id
        let viewModel = TodayViewModel(repository: repository)
        XCTAssertNil(viewModel.open(.choose))
        XCTAssertNil(viewModel.open(.continueWorkout))
        XCTAssertNil(try repository.activeWorkout())

        let started = try XCTUnwrap(viewModel.open(.start(savedWorkout: id)))
        XCTAssertEqual(try repository.workout(id: started.id)?.name, "Legs")
        XCTAssertEqual(try repository.workout(id: started.id)?.sets.count, 2)

        // Tapping again returns to it rather than starting another.
        XCTAssertEqual(viewModel.open(.start(savedWorkout: id))?.id, started.id)
        XCTAssertEqual(viewModel.open(.continueWorkout)?.id, started.id)
        XCTAssertEqual(try repository.workouts().count, 1)
    }

    func testTappingADeletedWorkoutExplains() throws {
        let saved = try repository.createSaved("Legs", [("Squat", 2)])
        let token = try XCTUnwrap(saved.token)
        try repository.deleteSavedWorkout(id: saved)
        for id in [token, "nonsense"] {
            let viewModel = TodayViewModel(repository: repository)
            XCTAssertNil(viewModel.open(.start(savedWorkout: id)))
            XCTAssertEqual(viewModel.errorMessage, "This item no longer exists.")
        }
    }
}
