import XCTest
@testable import SmartSetAI

@MainActor
private final class FakePresenter: ActivityPresenter {
    var shownWorkout: Date?
    var isAppOpen = true
    private(set) var rest: ClosedRange<Date>?
    private(set) var starts = 0

    func start(_ attributes: WorkoutActivityAttributes, rest: ClosedRange<Date>?) throws {
        guard isAppOpen else { throw CocoaError(.featureUnsupported) }
        starts += 1
        shownWorkout = attributes.startedAt
        self.rest = rest
    }
    func update(rest: ClosedRange<Date>?) async { self.rest = rest }
    func end() async { shownWorkout = nil }
}

@MainActor
final class WorkoutActivityTests: XCTestCase {
    private var presenter: FakePresenter!
    private var defaults: UserDefaults!
    private var controller: WorkoutActivityController!
    private let suite = "WorkoutActivityTests"
    private let start = Date(timeIntervalSince1970: 1_750_000_000)

    override func setUp() async throws {
        presenter = FakePresenter()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        controller = WorkoutActivityController(presenter: presenter, defaults: defaults)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func workout(_ offset: TimeInterval = 0) -> WorkoutActivityAttributes {
        WorkoutActivityAttributes(name: "Legs", startedAt: start + offset)
    }

    func testLastsForTheWholeWorkout() async {
        await controller.show(workout(), rest: nil).value
        XCTAssertEqual(presenter.shownWorkout, start)
        let rest = start...(start + 90)
        controller.show(workout(), rest: nil)
        await controller.show(workout(), rest: rest).value
        XCTAssertEqual(presenter.rest, rest)
        XCTAssertEqual(presenter.starts, 1)
        await controller.show(nil, rest: nil).value
        XCTAssertNil(presenter.shownWorkout)
    }

    func testStaysAwayOnceSwipedAwayUntilTheNextWorkout() async {
        await controller.show(workout(), rest: nil).value
        presenter.shownWorkout = nil
        await controller.show(workout(), rest: nil).value
        XCTAssertNil(presenter.shownWorkout)
        await controller.show(workout(3600), rest: nil).value
        XCTAssertEqual(presenter.shownWorkout, start + 3600)
    }

    func testTriesAgainIfTheAppWasNotOpen() async {
        presenter.isAppOpen = false
        await controller.show(workout(), rest: nil).value
        XCTAssertNil(presenter.shownWorkout)
        presenter.isAppOpen = true
        await controller.show(workout(), rest: nil).value
        XCTAssertEqual(presenter.shownWorkout, start)
    }

    func testPublisherConnectsSetsRestAndButtons() async throws {
        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        let timer = RestTimer(notifier: FakeRestNotifier(), defaults: defaults)
        let publisher = WorkoutPublisher(
            repository: repository, rest: timer, activity: controller, widget: WidgetUpdater(url: nil)
        )
        repository.onChange = { publisher.workoutChanged($0) }
        let saved = try repository.createSaved("Legs", [("Squat", 2)])
        let id = try repository.startWorkout(fromSaved: saved, at: start)
        try repository.logSet(exerciseNamed: "Squat", weightKg: 60, reps: 5)
        let rest = try XCTUnwrap(timer.rest)
        await publisher.publish()?.value
        XCTAssertEqual(presenter.rest, rest)

        await publisher.handle(.add(seconds: 15))
        XCTAssertEqual(presenter.rest?.upperBound, rest.upperBound + 15)
        await publisher.handle(.skip)
        XCTAssertNil(presenter.rest)
        XCTAssertNil(timer.rest)

        try repository.finishWorkout(id: id, at: start + 60)
        await publisher.publish()?.value
        XCTAssertNil(presenter.shownWorkout)
    }
}
