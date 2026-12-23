import XCTest
@testable import SmartSetAI

@MainActor
final class FakeHealthReader: HealthReader {
    var isAvailable = true
    var data = HealthData()
    var shouldFail = false
    var onRead: (() async -> Void)?
    private(set) var readCount = 0

    func requestAccess() async throws {
        if shouldFail { throw CocoaError(.featureUnsupported) }
    }

    func read(from start: Date, to end: Date) async throws -> HealthData {
        readCount += 1
        let result = data
        await onRead?()
        return result
    }
}

@MainActor
final class RecoveryStoreTests: XCTestCase {
    private var reader: FakeHealthReader!
    private var defaults: UserDefaults!
    private var now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_750_000_000))
        .addingTimeInterval(9 * 3600)
    private let suite = "RecoveryStoreTests"

    override func setUp() async throws {
        reader = FakeHealthReader()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    private func makeStore() -> RecoveryStore {
        RecoveryStore(reader: reader, defaults: defaults, now: { [unowned self] in now })
    }

    private func sleep(hours: Double) -> HealthData {
        HealthData(sleep: [DateInterval(start: now.addingTimeInterval(-10 * 3600), duration: hours * 3600)])
    }

    private func score(hours: Double) -> RecoveryStatus {
        .ready(RecoveryScore(measures: [.sleep(hours: hours)])!)
    }

    func testReadsNothingUntilConnected() async {
        let store = makeStore()
        await store.refresh()
        XCTAssertEqual(store.status, .notConnected)
        XCTAssertEqual(reader.readCount, 0)
    }

    func testConnectingIsRememberedAndDisconnectingClearsTheScore() async {
        reader.data = sleep(hours: 6)
        let store = makeStore()
        await store.setConnected(true)?.value
        XCTAssertEqual(store.status, score(hours: 6))

        let reopened = makeStore()
        XCTAssertTrue(reopened.isConnected)
        XCTAssertEqual(reopened.status, .loading)

        store.setConnected(false)
        XCTAssertEqual(store.status, .notConnected)
        XCTAssertFalse(makeStore().isConnected)
    }

    /// Apple Health looks empty both when access was denied and when there are no records.
    func testDeniedAccessLooksLikeNoData() async {
        let store = makeStore()
        await store.setConnected(true)?.value
        XCTAssertEqual(store.status, .noData)
        XCTAssertEqual(store.status.explanation?.contains("allowed to read it"), true)
    }

    func testUnsupportedDeviceAndErrors() async {
        let store = makeStore()
        reader.shouldFail = true
        await store.setConnected(true)?.value
        XCTAssertEqual(store.status, .failed)
        reader.isAvailable = false
        await store.refresh()
        XCTAssertEqual(store.status, .notSupported)
        XCTAssertFalse(store.isSupported)
    }

    func testDisconnectingWhileReadingStaysDisconnected() async {
        reader.data = sleep(hours: 6)
        let store = makeStore()
        reader.onRead = { store.setConnected(false) }
        await store.setConnected(true)?.value
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(store.status, .notConnected)
    }

    func testOnlyTodaysScoreStaysWhileUpdating() async {
        reader.data = sleep(hours: 6)
        let store = makeStore()
        await store.setConnected(true)?.value

        var during: [RecoveryStatus] = []
        reader.onRead = { during.append(store.status) }
        await store.refresh()
        now.addTimeInterval(24 * 3600)
        await store.refresh()
        XCTAssertEqual(during, [score(hours: 6), .loading])
        // Nothing was recorded the second night.
        XCTAssertEqual(store.status, .noData)
    }

    func testEveryStatusWithoutAScoreIsExplained() {
        let statuses: [RecoveryStatus] = [
            .notConnected, .notSupported, .loading, .noData, .failed,
        ]
        for status in statuses { XCTAssertNotNil(status.explanation, status.summary) }
        XCTAssertNil(score(hours: 6).explanation)
        XCTAssertEqual(score(hours: 6).summary, "50, a bit low")
    }
}
