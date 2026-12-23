import XCTest
@testable import SmartSetAI

@MainActor
final class RecoveryScoreTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    /// 9 in the morning.
    private var now: Date { time(9) }

    /// Hours from midnight at the start of today. Negative is yesterday.
    private func time(_ hour: Double) -> Date {
        calendar.startOfDay(for: Date(timeIntervalSince1970: 1_750_000_000))
            .addingTimeInterval(hour * 3600)
    }

    private func slept(_ start: Double, _ end: Double) -> DateInterval {
        DateInterval(start: time(start), end: time(end))
    }

    private func score(_ data: HealthData) -> RecoveryScore? {
        RecoveryScore(from: data, now: now, calendar: calendar)
    }

    /// The same reading at noon on each of the days before yesterday evening, plus today's.
    private func samples(usual: Double, days: Int, today: Double?) -> [HealthData.Sample] {
        (0..<days).map { .init(date: time(-12 - 24 * Double($0)), value: usual) }
            + (today.map { [.init(date: time(3), value: $0)] } ?? [])
    }

    // MARK: Each measure

    func testMeasureLimits() {
        typealias Measure = RecoveryScore.Measure
        let cases: [(Measure, Double)] = [
            (.sleep(hours: 9), 100), (.sleep(hours: 8), 100), (.sleep(hours: 6), 50),
            (.sleep(hours: 4), 0), (.sleep(hours: 2), 0),
            (.heartRateVariability(today: 60, usual: 50), 100),
            (.heartRateVariability(today: 50, usual: 50), 100),
            (.heartRateVariability(today: 25, usual: 50), 0),
            (.restingHeartRate(today: 50, usual: 55), 100),
            (.restingHeartRate(today: 60, usual: 55), 50),
            (.restingHeartRate(today: 70, usual: 55), 0),
            (.workouts(minutes: 0), 100), (.workouts(minutes: 60), 100),
            (.workouts(minutes: 120), 50), (.workouts(minutes: 200), 0),
        ]
        for (measure, expected) in cases {
            XCTAssertEqual(measure.score, expected, accuracy: 0.001, "\(measure)")
        }
    }

    func testMissingMeasuresAreLeftOut() throws {
        XCTAssertEqual(RecoveryScore(measures: [.sleep(hours: 6)])?.value, 50)
        // (40 × 50 + 20 × 100) / 60
        XCTAssertEqual(RecoveryScore(measures: [
            .sleep(hours: 6), .restingHeartRate(today: 55, usual: 55),
        ])?.value, 67)
        // (40 × 0 + 30 × 100 + 20 × 100 + 10 × 100) / 100
        XCTAssertEqual(RecoveryScore(measures: [
            .sleep(hours: 4), .heartRateVariability(today: 50, usual: 50),
            .restingHeartRate(today: 55, usual: 55), .workouts(minutes: 0),
        ])?.value, 60)
    }

    func testNothingOrOnlyWorkoutsGivesNoScore() {
        XCTAssertNil(score(HealthData()))
        XCTAssertNil(score(HealthData(workouts: [slept(-10, -9)])))
    }

    func testLevels() throws {
        func level(_ percent: Double) throws -> RecoveryScore.Level {
            try XCTUnwrap(RecoveryScore(measures: [.sleep(hours: 4 + percent / 25)])).level
        }
        XCTAssertEqual(try level(70), .good)
        XCTAssertEqual(try level(69), .bitLow)
        XCTAssertEqual(try level(40), .bitLow)
        XCTAssertEqual(try level(39), .low)
    }

    // MARK: Reading the data

    func testSleepAcrossMidnightCountsOverlapsOnce() {
        // 11 pm to 3 am, a copy inside it, one overlapping its end, then a gap.
        let data = HealthData(sleep: [slept(2, 5), slept(-1, 3), slept(0, 1), slept(5.5, 7)])
        XCTAssertEqual(score(data)?.measures, [.sleep(hours: 7.5)])
    }

    func testOnlyLastNightCounts() {
        XCTAssertNil(score(HealthData(sleep: [slept(-26, -18)])))
        // Partly before 6 pm, so only the part after it counts.
        XCTAssertEqual(
            score(HealthData(sleep: [slept(-8, -4)]))?.measures, [.sleep(hours: 2)]
        )
    }

    func testUsualNeedsSevenDaysAndAReadingToday() {
        XCTAssertNil(score(HealthData(restingHeartRate: samples(usual: 55, days: 6, today: 60))))
        XCTAssertNil(score(HealthData(restingHeartRate: samples(usual: 55, days: 9, today: nil))))
        XCTAssertEqual(
            score(HealthData(restingHeartRate: samples(usual: 55, days: 7, today: 60)))?.measures,
            [.restingHeartRate(today: 60, usual: 55)]
        )
    }

    func testOneOddDayBarelyChangesTheUsual() {
        var hrv = samples(usual: 50, days: 9, today: 40)
        // Many readings on one day still count as one day.
        hrv += (0..<20).map { _ in .init(date: time(-24 * 12), value: 200) }
        // Too long ago to count.
        hrv += (30..<60).map { .init(date: time(-24 * Double($0)), value: 10) }
        XCTAssertEqual(
            score(HealthData(heartRateVariability: hrv))?.measures,
            [.heartRateVariability(today: 40, usual: 50)]
        )
    }

    func testWorkoutsYesterday() {
        let sleep = [slept(-1, 7)]
        // Today's workout doesn't count, but shows that workouts can be read.
        XCTAssertEqual(
            score(HealthData(sleep: sleep, workouts: [slept(8, 9)]))?.measures.last,
            .workouts(minutes: 0)
        )
        XCTAssertEqual(
            score(HealthData(sleep: sleep, workouts: [slept(-10, -8), slept(-10, -8)]))?
                .measures.last,
            .workouts(minutes: 120)
        )
    }

    // MARK: Wording

    func testAdvice() throws {
        XCTAssertNil(try XCTUnwrap(RecoveryScore(measures: [.sleep(hours: 8)])).advice)
        let bitLow = try XCTUnwrap(RecoveryScore(measures: [.sleep(hours: 6)]))
        XCTAssertEqual(bitLow.summary, "50, a bit low")
        XCTAssertEqual(
            bitLow.advice,
            "Your recovery is a bit low: you slept 6 h. Take it easier if you feel tired."
        )
        let low = try XCTUnwrap(RecoveryScore(measures: [.sleep(hours: 4.5)]))
        XCTAssertEqual(
            low.advice,
            "Your recovery is low: you slept 4 h 30 min. Consider going lighter today. "
                + "It's up to you."
        )
    }

    func testAdviceNamesTheMainCause() throws {
        let score = try XCTUnwrap(RecoveryScore(measures: [
            .sleep(hours: 8), .heartRateVariability(today: 25, usual: 50),
            .restingHeartRate(today: 65, usual: 55),
        ]))
        XCTAssertEqual(score.mainCause, .heartRateVariability(today: 25, usual: 50))
    }

    func testDetails() {
        typealias Measure = RecoveryScore.Measure
        XCTAssertEqual(Measure.sleep(hours: 17.0 / 3).detail, "Slept 5 h 40 min (goal: 8 h)")
        XCTAssertEqual(
            Measure.restingHeartRate(today: 61.6, usual: 55).detail, "62 bpm (usually 55 bpm)"
        )
        XCTAssertEqual(
            Measure.heartRateVariability(today: 40, usual: 52).detail, "40 ms (usually 52 ms)"
        )
        XCTAssertEqual(Measure.workouts(minutes: 0).detail, "None")
        XCTAssertEqual(Measure.workouts(minutes: 45).detail, "45 min")
    }
}
