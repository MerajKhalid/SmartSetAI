import XCTest
@testable import SmartSetAIWatch

@MainActor
private final class FakePhone: PhoneConnection {
    var onSnapshot: ((Data) -> Void)?
    var onReachable: (() -> Void)?
    private(set) var sent: [SetDone] = []

    func send(setDone: Data) {
        sent.append(try! JSONDecoder().decode(SetDone.self, from: setDone))
    }
    func answer(_ snapshot: WorkoutSnapshot) {
        onSnapshot?(try! JSONEncoder().encode(snapshot))
    }
}

@MainActor
private final class FakeRecorder: WorkoutRecorder {
    var onHeartRate: ((Int) -> Void)?
    var isAllowed = true
    var canResume = false
    private(set) var log: [String] = []
    private(set) var end: Date?

    func start() async throws {
        log.append("start")
        if !isAllowed { throw CocoaError(.featureUnsupported) }
    }
    func resume() async -> Bool {
        log.append("resume")
        return canResume
    }
    func finish(at date: Date) async {
        log.append("finish")
        end = date
    }
    func discard() async { log.append("discard") }
}

@MainActor
final class WatchWorkoutModelTests: XCTestCase {
    private var phone: FakePhone!
    private var recorder: FakeRecorder!
    private var defaults: UserDefaults!
    private var model: WatchWorkoutModel!
    private var now = Date(timeIntervalSince1970: 1_750_000_000)
    private let suite = "WatchWorkoutModelTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        recorder = FakeRecorder()
        open()
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func open() {
        phone = FakePhone()
        model = WatchWorkoutModel(
            connection: phone, recorder: recorder, defaults: defaults,
            now: { [unowned self] in now }
        )
    }

    private func snapshot(
        _ id: String? = "legs", done: Bool = false, handled: [UUID] = [],
        finished: [WorkoutSnapshot.Finished] = [], rest: ClosedRange<Date>? = nil
    ) -> WorkoutSnapshot {
        now += 1
        return WorkoutSnapshot(
            workout: id.map {
                .init(id: $0, name: $0, startedAt: now, exercises: [
                    .init(id: "squat", name: "Squat", sets: [
                        .init(id: "1", weightKg: 60, reps: 5, isCompleted: done),
                        .init(id: "2", weightKg: 60, reps: 5, isCompleted: false),
                    ]),
                ])
            },
            recentlyFinished: finished, unit: .kg, rest: rest, handled: handled, sentAt: now
        )
    }

    private var firstSet: WorkoutSnapshot.SetItem? { model.workout?.exercises[0].sets[0] }

    func testShowsASetAsDoneBeforeThePhoneConfirms() throws {
        XCTAssertNil(model.workout)
        phone.answer(snapshot())
        model.markDone(set: "1", weightKg: 62.5, reps: 6)
        XCTAssertEqual(firstSet, .init(id: "1", weightKg: 62.5, reps: 6, isCompleted: true))
        XCTAssertTrue(model.isWaitingForPhone)
        let sent = try XCTUnwrap(phone.sent.first)
        XCTAssertEqual(sent.date, now)

        // Another change on the iPhone, from before it got the set, doesn't undo it.
        phone.answer(snapshot())
        XCTAssertEqual(firstSet?.isCompleted, true)

        phone.answer(snapshot(done: true, handled: [sent.id]))
        XCTAssertFalse(model.isWaitingForPhone)
        XCTAssertEqual(firstSet?.weightKg, 60, "The iPhone's numbers count")
    }

    func testRemembersWaitingSetsWhenReopened() {
        phone.answer(snapshot())
        model.markDone(set: "1", weightKg: 62.5, reps: 6)
        open()
        phone.answer(snapshot())
        XCTAssertEqual(firstSet?.isCompleted, true)
        phone.answer(snapshot("push"))
        phone.answer(snapshot(nil))
        XCTAssertFalse(model.isWaitingForPhone, "That workout is over")
    }

    func testSendsWaitingSetsAgainWhenThePhoneIsBack() {
        phone.answer(snapshot())
        model.markDone(set: "1", weightKg: 62.5, reps: 6)
        phone.onReachable?()
        XCTAssertEqual(phone.sent.count, 2)
        XCTAssertEqual(phone.sent[0], phone.sent[1], "The same set, so the iPhone can ignore it")
        phone.answer(snapshot(done: true, handled: [phone.sent[0].id]))
        phone.onReachable?()
        XCTAssertEqual(phone.sent.count, 2)
    }

    func testIgnoresOlderSnapshots() {
        let old = snapshot()
        phone.answer(snapshot(done: true))
        phone.answer(old)
        XCTAssertEqual(firstSet?.isCompleted, true)
    }

    func testShowsOnlyARestThatIsNotOver() {
        phone.answer(snapshot(rest: now...(now + 90)))
        XCTAssertNotNil(model.rest)
        phone.answer(snapshot(rest: (now - 90)...now))
        XCTAssertNil(model.rest)
    }

    func testRestEndsWithATap() async throws {
        phone.answer(snapshot(rest: now...(now + 1.1)))
        try await Task.sleep(for: .seconds(0.5))
        XCTAssertNil(model.rest)
        XCTAssertEqual(model.restsFinished, 1)
    }

    func testRecordsTheHeartRateAndSavesAFinishedWorkout() async {
        phone.answer(snapshot())
        phone.answer(snapshot())
        await model.recording?.value
        recorder.onHeartRate?(120)
        XCTAssertEqual(model.heartRate, 120)
        let end = now
        phone.answer(snapshot(nil, finished: [.init(id: "legs", endedAt: end)]))
        await model.recording?.value
        XCTAssertEqual(recorder.log, ["start", "finish"])
        XCTAssertEqual(recorder.end, end)
        XCTAssertNil(model.heartRate)
    }

    func testDiscardsADeletedWorkoutAndStartsTheNext() async {
        phone.answer(snapshot())
        phone.answer(snapshot("push"))
        await model.recording?.value
        XCTAssertEqual(recorder.log, ["start", "discard", "start"])
    }

    func testCarriesOnAfterTheAppWasClosed() async {
        phone.answer(snapshot())
        await model.recording?.value
        recorder.canResume = true
        open()
        phone.answer(snapshot())
        phone.answer(snapshot(nil, finished: [.init(id: "legs", endedAt: now)]))
        await model.recording?.value
        XCTAssertEqual(recorder.log, ["start", "resume", "finish"])
    }

    func testSetsCanBeLoggedWithoutHealthAccess() async {
        recorder.isAllowed = false
        phone.answer(snapshot())
        phone.answer(snapshot())
        await model.recording?.value
        XCTAssertTrue(model.recordingFailed)
        XCTAssertEqual(recorder.log, ["start"], "Doesn't keep trying")
        model.markDone(set: "1", weightKg: 60, reps: 5)
        XCTAssertEqual(phone.sent.count, 1)
    }

    func testUnchangedWeightIsKeptExactly() {
        var input = SetInput(.init(id: "1", weightKg: 61.23, reps: 5, isCompleted: false), unit: .lb)
        XCTAssertEqual(input.weightKg, 61.23)
        input.weight += SetInput.weightStep
        XCTAssertEqual(input.weightKg, 61.23 + 2.5 * 0.45359237, accuracy: 0.0001)
        input.weight -= SetInput.weightStep
        XCTAssertEqual(input.weightKg, 61.23, accuracy: 0.0001)
    }

    func testTurningTheCrownChangesTheNumbersInSteps() {
        let planned = SetInput(.init(id: "1", weightKg: 60, reps: 5, isCompleted: false), unit: .kg)
        XCTAssertEqual(planned.turned(weightSteps: 0, repSteps: 0).weightKg, 60)
        let up = planned.turned(weightSteps: 2, repSteps: 3)
        XCTAssertEqual(up.weightKg, 65)
        XCTAssertEqual(up.reps, 8)
        XCTAssertEqual(planned.turned(weightSteps: 0.4, repSteps: 0.4).reps, 5)
    }

    func testTheCrownStopsAtTheLimits() {
        let planned = SetInput(.init(id: "1", weightKg: 61, reps: 5, isCompleted: false), unit: .kg)
        let lowest = planned.turned(
            weightSteps: planned.weightStepLimits.lowerBound, repSteps: planned.repStepLimits.lowerBound
        )
        XCTAssertEqual(lowest.weightKg, 0)
        XCTAssertEqual(lowest.reps, 0)
        let highest = planned.turned(
            weightSteps: planned.weightStepLimits.upperBound, repSteps: planned.repStepLimits.upperBound
        )
        XCTAssertEqual(highest.weightKg, SetInput.maxWeight)
        XCTAssertEqual(highest.reps, SetInput.maxReps)
    }
}
