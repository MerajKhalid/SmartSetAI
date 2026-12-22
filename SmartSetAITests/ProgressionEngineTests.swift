import XCTest
@testable import SmartSetAI

@MainActor
final class ProgressionEngineTests: XCTestCase {
    private let today = Date(timeIntervalSince1970: 1_750_000_000)
    private let english = Locale(identifier: "en_US")
    private var utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    private func daysAgo(_ days: Int) -> Date { today.addingTimeInterval(Double(-days) * 86_400) }

    /// - Parameter workouts: Sets of each workout, newest first, two days apart. Weights are in `unit`.
    private func recommend(
        _ workouts: [[(Double, Int)]], unit: WeightUnit = .lb, range: RepRange? = nil,
        newestDaysAgo: Int = 2, lastDoneDaysAgo: Int? = nil
    ) -> Recommendation {
        let past = workouts.enumerated().map { index, sets in
            PastWorkout(
                date: daysAgo(newestDaysAgo + index * 2),
                sets: sets.map { PastSet(weightKg: unit.toKg($0.0), reps: $0.1) }
            )
        }
        return ProgressionEngine(range: range ?? .standard, unit: unit, calendar: utc).recommend(
            from: ExerciseHistory(
                workouts: past, lastDone: lastDoneDaysAgo.map(daysAgo) ?? past.first?.date
            ),
            on: today
        )
    }

    private func check(
        _ result: Recommendation, _ title: String?, _ reason: String, unit: WeightUnit = .lb,
        line: UInt = #line
    ) {
        XCTAssertEqual(result.title(unit: unit, locale: english), title, line: line)
        XCTAssertEqual(result.reasonText(unit: unit, locale: english), reason, line: line)
    }

    func testFirstWorkoutHasNoNumbers() {
        let result = recommend([])
        XCTAssertNil(result.weightKg)
        check(result, nil, "First time: pick a weight you can lift 6–8 times")
        check(recommend([[]]), nil, "First time: pick a weight you can lift 6–8 times")
    }

    func testRepsDecideTheNextWeight() {
        check(recommend([[(135, 5)]]), "Try 130 lb × 6", "Only 5 reps at 135 lb → −5 lb")
        check(recommend([[(135, 6)]]), "Try 135 lb × 7", "6 reps at 135 lb last time → aim for 7")
        check(recommend([[(135, 8)]]), "Try 135 lb × 9", "8 reps at 135 lb last time → aim for 9")
        check(recommend([[(135, 9)]]), "Try 140 lb × 6", "Hit 9 reps at 135 lb → +5 lb")
        check(recommend([[(135, 1)]]), "Try 130 lb × 6", "Only 1 rep at 135 lb → −5 lb")
        XCTAssertEqual(
            recommend([[(135, 9)]]).reason,
            .aboveRange(reps: 9, weightKg: WeightUnit.lb.toKg(135), stepKg: WeightUnit.lb.toKg(5))
        )
    }

    func testKilogramsUseTheirOwnStep() {
        check(
            recommend([[(60, 9)]], unit: .kg), "Try 62.5 kg × 6", "Hit 9 reps at 60 kg → +2.5 kg",
            unit: .kg
        )
        XCTAssertEqual(recommend([[(60, 5)]], unit: .kg).weightKg, 57.5)
    }

    func testFirstSetDecidesEvenWhenLaterSetsFail() {
        XCTAssertEqual(recommend([[(100, 9), (100, 8), (100, 7)]]).title(unit: .lb), "Try 105 lb × 6")
        XCTAssertEqual(recommend([[(100, 5), (100, 5), (100, 4)]]).title(unit: .lb), "Try 95 lb × 6")
        XCTAssertEqual(recommend([[(100, 7), (100, 6), (100, 5)]]).title(unit: .lb), "Try 100 lb × 8")
    }

    func testWarmUpsAndLighterSetsAreIgnored() {
        let result = recommend([[(45, 12), (95, 5), (135, 7), (115, 12)]])
        XCTAssertEqual(result.title(unit: .lb), "Try 135 lb × 8")
        XCTAssertEqual(result.previousWeightKg, WeightUnit.lb.toKg(135))
    }

    func testCustomRanges() {
        let range = RepRange(low: 10, high: 15)
        XCTAssertEqual(recommend([[(50, 9)]], range: range).title(unit: .lb), "Try 45 lb × 10")
        XCTAssertEqual(recommend([[(50, 15)]], range: range).title(unit: .lb), "Try 50 lb × 16")
        XCTAssertEqual(recommend([[(50, 16)]], range: range).title(unit: .lb), "Try 55 lb × 10")
        // With a low of 1, no completed set can be below the range.
        XCTAssertEqual(
            recommend([[(50, 1)]], range: RepRange(low: 1, high: 3)).title(unit: .lb), "Try 50 lb × 2"
        )
    }

    func testLongBreakStartsAtThreeWeeks() {
        XCTAssertEqual(recommend([[(200, 7)]], newestDaysAgo: 20).title(unit: .lb), "Try 200 lb × 8")
        check(
            recommend([[(200, 7)]], newestDaysAgo: 21), "Try 180 lb × 7",
            "21 days since last time → ease back in"
        )
        // It wins over going heavier, and the reps stay in the range.
        XCTAssertEqual(recommend([[(135, 12)]], newestDaysAgo: 40).title(unit: .lb), "Try 120 lb × 8")
        XCTAssertEqual(recommend([[(135, 3)]], newestDaysAgo: 40).title(unit: .lb), "Try 120 lb × 6")
    }

    func testDoingItInAnotherWorkoutIsNotABreak() {
        XCTAssertEqual(
            recommend([[(200, 7)]], newestDaysAgo: 30, lastDoneDaysAgo: 3).title(unit: .lb),
            "Try 200 lb × 8"
        )
    }

    func testPlateauNeedsThreeWorkoutsWithoutProgress() {
        check(
            recommend([[(100, 7)], [(100, 6)], [(100, 7)]]), "Try 90 lb × 7",
            "No progress in 3 workouts at 100 lb → go lighter, then build up"
        )
        let stillProgressing: [[[(Double, Int)]]] = [
            [[(100, 7)], [(100, 7)]],
            [[(100, 8)], [(100, 7)], [(100, 7)]],
            [[(100, 7)], [(100, 8)], [(100, 7)]],
            [[(100, 7)], [(100, 7)], [(95, 9)]],
            // The first workout after a deload.
            [[(90, 7)], [(100, 7)], [(100, 7)], [(100, 7)]],
        ]
        for workouts in stillProgressing {
            guard case .addRep = recommend(workouts).reason else {
                XCTFail("\(workouts)")
                continue
            }
        }
    }

    func testLeavingTheRangeWinsOverAPlateau() {
        XCTAssertEqual(
            recommend([[(100, 9)], [(100, 9)], [(100, 9)]]).title(unit: .lb), "Try 105 lb × 6"
        )
        XCTAssertEqual(
            recommend([[(100, 5)], [(100, 5)], [(100, 5)]]).title(unit: .lb), "Try 95 lb × 6"
        )
    }

    func testBodyWeightOnlyChangesReps() {
        check(recommend([[(0, 12)]]), "Try 13 reps", "12 reps last time → aim for 13")
        XCTAssertEqual(recommend([[(0, 3)]]).title(unit: .lb), "Try 4 reps")
        XCTAssertEqual(recommend([[(0, 7)], [(0, 7)], [(0, 7)]]).title(unit: .lb), "Try 8 reps")
        check(
            recommend([[(0, 12)]], newestDaysAgo: 30), "Try 12 reps",
            "30 days since last time → ease back in"
        )
    }

    func testVeryLightWeightsAreNeverReducedToNothing() {
        XCTAssertEqual(recommend([[(5, 4)]]).title(unit: .lb), "Try 5 lb × 5")
        XCTAssertEqual(recommend([[(5, 7)]], newestDaysAgo: 30).title(unit: .lb), "Try 5 lb × 7")
        XCTAssertEqual(recommend([[(5, 7)], [(5, 7)], [(5, 7)]]).title(unit: .lb), "Try 5 lb × 8")
    }

    func testRepeatedPoundIncreasesStayRound() {
        var pounds = 45.0
        for _ in 0..<50 {
            let kg = recommend([[(pounds, 9)]]).weightKg!
            pounds += 5
            XCTAssertEqual(WeightUnit.lb.fromKg(kg), pounds, accuracy: 0.0001)
        }
    }

    func testExplanationUsesTheChosenNumbers() {
        XCTAssertTrue(RepRange.standard.explanation.contains("reaches 9 reps"))
        XCTAssertTrue(RepRange.standard.explanation.contains("At 5 or fewer"))
        XCTAssertFalse(RepRange(low: 1, high: 3).explanation.contains("lighter"))
    }

    func testRepRangeIsSavedAsText() {
        XCTAssertEqual(RepRange.standard.rawValue, "6-8")
        XCTAssertEqual(RepRange(rawValue: "10-15"), RepRange(low: 10, high: 15))
        for bad in ["", "6", "6-", "a-b", "8-6", "6-8-10", "-6-8"] {
            XCTAssertNil(RepRange(rawValue: bad), bad)
        }
        XCTAssertEqual(RepRange(low: 0, high: 99), RepRange(low: 1, high: 30))
        XCTAssertEqual(RepRange(low: 9, high: 7), RepRange(low: 9, high: 9))
        XCTAssertEqual(RepRange(low: 5, high: 5).text, "5")
    }
}
