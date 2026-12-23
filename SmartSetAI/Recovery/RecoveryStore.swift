import Foundation
import Observation

enum RecoveryStatus: Equatable {
    case notConnected
    /// This device has no Apple Health.
    case notSupported
    case loading
    /// Also what it looks like when the user didn't allow access.
    case noData
    case failed
    case ready(RecoveryScore)

    var score: RecoveryScore? {
        if case .ready(let score) = self { return score }
        return nil
    }
}

/// Today's recovery, shared by every screen and the coach. Health data is kept in memory only.
@Observable
final class RecoveryStore {
    static let connectedKey = "connectsAppleHealth"

    private(set) var isConnected: Bool
    private(set) var status: RecoveryStatus

    @ObservationIgnored private let reader: any HealthReader
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var scoredAt: Date?
    /// Counts up, so that a slow answer to an older request can be ignored.
    @ObservationIgnored private var request = 0

    init(
        reader: any HealthReader, defaults: UserDefaults = .standard,
        calendar: Calendar = .current, now: @escaping () -> Date = { .now }
    ) {
        self.reader = reader
        self.defaults = defaults
        self.calendar = calendar
        self.now = now
        let isConnected = defaults.bool(forKey: Self.connectedKey)
        self.isConnected = isConnected
        status = isConnected ? .loading : .notConnected
    }

    var isSupported: Bool { reader.isAvailable }

    /// The returned task finishes when the first score has been worked out.
    @discardableResult
    func setConnected(_ connected: Bool) -> Task<Void, Never>? {
        isConnected = connected
        defaults.set(connected, forKey: Self.connectedKey)
        guard connected else {
            request += 1
            scoredAt = nil
            status = .notConnected
            return nil
        }
        return Task { await refresh() }
    }

    func refresh() async {
        guard isConnected else { return }
        guard reader.isAvailable else {
            status = .notSupported
            return
        }
        request += 1
        let current = request
        let date = now()
        // Today's score stays on screen while it's updated, but yesterday's must not.
        let isFromToday = scoredAt.map { calendar.isDate($0, inSameDayAs: date) } ?? false
        if status.score == nil || !isFromToday { status = .loading }

        let new: RecoveryStatus
        do {
            // Asks again only if it never has, such as after moving to a new iPhone.
            try await reader.requestAccess()
            let start = calendar.date(
                byAdding: .day, value: -RecoveryScore.usualDays, to: calendar.startOfDay(for: date)
            ) ?? date
            let data = try await reader.read(from: start, to: date)
            new = RecoveryScore(from: data, now: date, calendar: calendar)
                .map { .ready($0) } ?? .noData
        } catch {
            new = .failed
        }
        guard current == request else { return }
        status = new
        scoredAt = date
    }
}
