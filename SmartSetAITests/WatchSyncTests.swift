import SwiftData
import XCTest
@testable import SmartSetAI

@MainActor
private final class FakeWatch: WatchConnection {
    var onReceive: ((Data) -> Data?)?
    var onReady: (() -> Void)?
    private(set) var snapshots: [WorkoutSnapshot] = []

    func send(snapshot: Data) {
        snapshots.append(try! JSONDecoder().decode(WorkoutSnapshot.self, from: snapshot))
    }

    /// Returns the iPhone's answer.
    @discardableResult
    func log(_ done: SetDone) throws -> WorkoutSnapshot {
        let answer = try XCTUnwrap(onReceive?(JSONEncoder().encode(done)))
        return try JSONDecoder().decode(WorkoutSnapshot.self, from: answer)
    }
}

@MainActor
final class WatchSyncTests: XCTestCase {
    private var repository: SwiftDataWorkoutRepository!
    private var watch: FakeWatch!
    private var rest: RestTimer!
    private var sync: WatchSync!
    private var publisher: WorkoutPublisher!
    private var defaults: UserDefaults!
    private var workoutID: PersistentIdentifier!
    private var now = Date(timeIntervalSince1970: 1_750_000_000)
    private let suite = "WatchSyncTests"

    /// Starts a workout with three sets of squats.
    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        defaults.set("lb", forKey: WeightUnit.storageKey)
        repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(inMemory: true)
        )
        watch = FakeWatch()
        rest = RestTimer(
            notifier: FakeRestNotifier(), defaults: defaults, now: { [unowned self] in now }
        )
        connect()
        let saved = try repository.createSaved("Legs", [("Squat", 3)])
        workoutID = try repository.startWorkout(fromSaved: saved, at: now)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func connect() {
        sync = WatchSync(
            repository: repository, rest: rest, connection: watch, defaults: defaults,
            now: { [unowned self] in now }
        )
        publisher = WorkoutPublisher(
            repository: repository, rest: rest, activity: nil, widget: WidgetUpdater(url: nil),
            watch: sync
        )
        repository.onChange = { [unowned self] in publisher.workoutChanged($0) }
        rest.onChange = { [unowned self] in publisher.publish() }
    }

    private var sets: [ExerciseSet] {
        get throws { try repository.workout(id: workoutID)!.sortedEntries[0].sortedSets }
    }

    private func done(_ index: Int, kg: Double = 60, secondsAgo: Double = 0) throws -> SetDone {
        SetDone(
            id: UUID(), setID: try XCTUnwrap(try sets[index].persistentModelID.token),
            weightKg: kg, reps: 5, date: now.addingTimeInterval(-secondsAgo)
        )
    }

    func testSendsTheWorkoutAfterEachChange() throws {
        let first = try XCTUnwrap(watch.snapshots.last)
        XCTAssertEqual(first.workout?.name, "Legs")
        XCTAssertEqual(first.workout?.exercises.map(\.name), ["Squat"])
        XCTAssertEqual(first.workout?.exercises[0].sets.count, 3)
        XCTAssertEqual(first.unit, .lb)

        let count = watch.snapshots.count
        sync.send()
        XCTAssertEqual(watch.snapshots.count, count, "Nothing changed")
        watch.onReady?()
        XCTAssertEqual(watch.snapshots.count, count + 1, "A newly installed watch app needs it")
    }

    func testSavesASetFromTheWatchAndRests() throws {
        let done = try done(0)
        let answer = try watch.log(done)
        XCTAssertTrue(try sets[0].isCompleted)
        XCTAssertEqual(try sets[0].weightKg, 60)
        XCTAssertEqual(try sets[0].reps, 5)
        XCTAssertEqual(sync.changeCount, 1)
        XCTAssertEqual(rest.rest?.upperBound, now + 90)
        XCTAssertEqual(answer.workout?.exercises[0].sets[0].isCompleted, true)
        XCTAssertEqual(answer.handled, [done.id])
        XCTAssertEqual(answer.rest, rest.rest)
        // The snapshot sent while saving must also say so, or the watch would keep waiting.
        XCTAssertEqual(watch.snapshots.last?.handled, [done.id])
    }

    func testTheSameSetTwiceKeepsLaterCorrections() throws {
        let done = try done(0)
        try watch.log(done)
        try repository.updateSet(
            id: sets[0].persistentModelID, weightKg: 70, reps: 6, isCompleted: true
        )
        // Even if the app was closed in between.
        connect()
        try watch.log(done)
        XCTAssertEqual(try sets[0].weightKg, 70)
        XCTAssertEqual(sync.changeCount, 0)
    }

    func testLateSetsRestOnlyForWhatIsLeft() throws {
        try watch.log(done(0, secondsAgo: 30))
        XCTAssertEqual(rest.rest?.upperBound, now + 60)
        try watch.log(done(1, secondsAgo: 60))
        XCTAssertEqual(rest.rest?.upperBound, now + 60, "An older set doesn't shorten the rest")

        rest.stop()
        try repository.addSet(
            toEntry: repository.workout(id: workoutID)!.sortedEntries[0].persistentModelID
        )
        try watch.log(done(2, secondsAgo: 600))
        XCTAssertTrue(try sets[2].isCompleted)
        XCTAssertNil(rest.rest)
    }

    func testIgnoresDeletedSetsAndOldWorkouts() throws {
        let deleted = try done(2)
        try repository.deleteSet(id: sets[2].persistentModelID)
        XCTAssertEqual(try watch.log(deleted).handled, [deleted.id])
        XCTAssertEqual(try sets.count, 2)

        try watch.log(done(0))
        let late = try done(0, kg: 100)
        try repository.finishWorkout(id: workoutID, at: now + 60)
        try watch.log(late)
        XCTAssertEqual(try sets.map(\.weightKg), [60])
        XCTAssertNil(watch.onReceive?(Data("nonsense".utf8)).flatMap {
            try? JSONDecoder().decode(SetDone.self, from: $0)
        })
    }

    func testTellsFinishedFromDeleted() throws {
        let token = try XCTUnwrap(workoutID.token)
        try watch.log(done(0))
        try repository.finishWorkout(id: workoutID, at: now + 60)
        XCTAssertNil(watch.snapshots.last?.workout)
        XCTAssertEqual(watch.snapshots.last?.recentlyFinished, [.init(id: token, endedAt: now + 60)])

        let quick = try repository.startWorkout(fromSaved: nil, at: now + 120)
        try repository.deleteWorkout(id: quick)
        XCTAssertNil(watch.snapshots.last?.workout)
        XCTAssertEqual(watch.snapshots.last?.recentlyFinished.map(\.id), [token])
    }

    func testOpenWorkoutKeepsHalfTypedNumbers() throws {
        let viewModel = WorkoutViewModel(
            repository: repository, workout: WorkoutLink(id: workoutID),
            locale: Locale(identifier: "en_US")
        )
        viewModel.load(unit: .kg)
        let ids = viewModel.entries[0].sets.map(\.id)
        viewModel.setWeight("62.", forSet: ids[1])
        viewModel.setReps("5", forSet: ids[1])
        viewModel.setWeight("80", forSet: ids[2])

        try watch.log(done(0))
        viewModel.reloadKeepingEdits()
        var sets = viewModel.entries[0].sets
        XCTAssertTrue(sets[0].isCompleted)
        XCTAssertEqual(sets[0].weightText, "60")
        XCTAssertEqual(sets[1].weightText, "62.")
        XCTAssertEqual(sets[2].weightText, "80")
        XCTAssertEqual(sets[2].repsText, "")

        // The watch wins for the set it marked done.
        try watch.log(done(1))
        viewModel.reloadKeepingEdits()
        sets = viewModel.entries[0].sets
        XCTAssertEqual(sets[1].weightText, "60")
        XCTAssertTrue(sets[1].isCompleted)
    }
}
