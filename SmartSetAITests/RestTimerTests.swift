import XCTest
@testable import SmartSetAI

@MainActor
final class FakeRestNotifier: RestNotifier {
    var isAllowed = true
    var onRequest: (() -> Void)?
    private(set) var scheduled: Date?

    func requestAccess() async -> Bool {
        onRequest?()
        return isAllowed
    }
    func schedule(at date: Date) { scheduled = date }
    func cancel() { scheduled = nil }
}

@MainActor
final class RestTimerTests: XCTestCase {
    private var notifier: FakeRestNotifier!
    private var defaults: UserDefaults!
    private var now = Date(timeIntervalSince1970: 1_750_000_000)
    private let suite = "RestTimerTests"

    override func setUp() async throws {
        notifier = FakeRestNotifier()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func makeTimer() -> RestTimer {
        RestTimer(notifier: notifier, defaults: defaults, now: { [unowned self] in now })
    }

    private func secondsLeft(_ timer: RestTimer) -> TimeInterval? {
        timer.rest?.upperBound.timeIntervalSince(now)
    }

    func testStartsAfterASetForTheUsualTime() async {
        let timer = makeTimer()
        timer.workoutChanged(SavedChange(), hasActiveWorkout: true)
        XCTAssertNil(timer.rest)
        timer.workoutChanged(SavedChange(shouldRest: true), hasActiveWorkout: true)
        XCTAssertEqual(secondsLeft(timer), 90)

        defaults.set(120, forKey: RestSettings.secondsKey)
        await timer.start()?.value
        XCTAssertEqual(secondsLeft(timer), 120)
        XCTAssertEqual(notifier.scheduled, now.addingTimeInterval(120))
    }

    func testDoesNotStartWhenTurnedOff() {
        defaults.set(false, forKey: RestSettings.isOnKey)
        let timer = makeTimer()
        timer.workoutChanged(SavedChange(shouldRest: true), hasActiveWorkout: true)
        XCTAssertNil(timer.rest)
    }

    func testStopsWhenTheWorkoutIsOver() async {
        let timer = makeTimer()
        await timer.start()?.value
        timer.workoutChanged(SavedChange(), hasActiveWorkout: false)
        XCTAssertNil(timer.rest)
        XCTAssertNil(notifier.scheduled)
    }

    func testChangingTheTimeMovesTheNotification() async {
        let timer = makeTimer()
        await timer.start()?.value
        timer.add(seconds: 15)
        XCTAssertEqual(secondsLeft(timer), 105)
        XCTAssertEqual(notifier.scheduled, now.addingTimeInterval(105))
        now += 95
        timer.add(seconds: -15)
        XCTAssertNil(timer.rest)
        XCTAssertNil(notifier.scheduled)
        XCTAssertEqual(timer.finishedCount, 0)
    }

    func testSkippingWhileBeingAskedForPermissionSendsNothing() async {
        let timer = makeTimer()
        notifier.onRequest = { timer.stop() }
        await timer.start()?.value
        XCTAssertNil(notifier.scheduled)
    }

    func testCountsDownWithoutPermission() async {
        notifier.isAllowed = false
        let timer = makeTimer()
        await timer.start()?.value
        XCTAssertEqual(secondsLeft(timer), 90)
        XCTAssertNil(notifier.scheduled)
    }

    func testSurvivesReopeningTheApp() {
        makeTimer().start()
        now += 30
        XCTAssertEqual(secondsLeft(makeTimer()), 60)
        now += 60
        XCTAssertNil(makeTimer().rest)
    }

    func testVibratesOnlyIfItJustEnded() {
        let timer = makeTimer()
        timer.start()
        now += 89
        timer.finishIfOver()
        XCTAssertNotNil(timer.rest)
        now += 1
        timer.finishIfOver()
        XCTAssertNil(timer.rest)
        XCTAssertEqual(timer.finishedCount, 1)

        timer.start()
        now += 600
        timer.finishIfOver()
        XCTAssertNil(timer.rest)
        XCTAssertEqual(timer.finishedCount, 1)
    }

    func testSettingsText() {
        XCTAssertEqual(RestSettings.text(seconds: 90), "1:30")
    }

    func testSlidingChangesTheSizeOfTheBar() {
        XCTAssertEqual(RestBarSize.large.after(drag: 80), .small)
        XCTAssertEqual(RestBarSize.small.after(drag: -80), .large)
        // Too short, or toward the size it already has.
        XCTAssertEqual(RestBarSize.large.after(drag: 20), .large)
        XCTAssertEqual(RestBarSize.small.after(drag: -20), .small)
        XCTAssertEqual(RestBarSize.large.after(drag: -80), .large)
        XCTAssertEqual(RestBarSize.small.after(drag: 80), .small)
    }
}
