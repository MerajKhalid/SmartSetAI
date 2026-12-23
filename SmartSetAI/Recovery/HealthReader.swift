import Foundation

/// Where health records come from. A protocol so that tests can use made-up records.
protocol HealthReader {
    var isAvailable: Bool { get }
    /// Asks the user the first time only. Doesn't fail if they say no: Apple Health never tells
    /// apps about that, and it then looks as if there are no records.
    func requestAccess() async throws
    func read(from start: Date, to end: Date) async throws -> HealthData
}

enum HealthReaderFactory {
    /// Apple Health, or made-up records when a UI test asks for them.
    static func make() -> any HealthReader {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-healthScriptedLow") {
            return ScriptedHealthReader()
        }
        #endif
        return AppleHealthReader()
    }
}

#if DEBUG
/// Someone who only slept for 4 hours and 30 minutes.
private struct ScriptedHealthReader: HealthReader {
    let isAvailable = true
    func requestAccess() async throws {}

    func read(from start: Date, to end: Date) async throws -> HealthData {
        // Starts at 6 pm yesterday, so it's in the past at any time of day.
        let evening = Calendar.current.startOfDay(for: end).addingTimeInterval(-6 * 3600)
        return HealthData(sleep: [DateInterval(start: evening, duration: 4.5 * 3600)])
    }
}
#endif
