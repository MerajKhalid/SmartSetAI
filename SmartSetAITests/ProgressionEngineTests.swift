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
        kind: LoadKind = .standard, newestDaysAgo: Int = 2, lastDoneDaysAgo: Int? = nil
    ) -> Recommendation? {
        let past = workouts.enumerated().map { index, sets in
            PastWorkout(
                date: daysAgo(newestDaysAgo + index * 2),
                sets: sets.map { PastSet(weightKg: unit.toKg($0.0), reps: $0.1) }
            )
        }
        return ProgressionEngine(
            range: range ?? .standard, unit: unit, kind: kind, calendar: utc
        ).recommend(
            from: ExerciseHistory(
                workouts: past, lastDone: lastDoneDaysAgo.map(daysAgo) ?? past.first?.date
            ),
            on: today
        )
    }

    /// - Parameter last: The heaviest weight last time, or nil if it's the first time.
    private func nextSet(
        after done: [(Double, Int)], last: (Double, Int)?, kind: LoadKind = .standard
    ) -> Recommendation? {
        ProgressionEngine(range: .standard, unit: .lb, kind: kind).recommend(
            after: done.map { PastSet(weightKg: WeightUnit.lb.toKg($0.0), reps: $0.1) },
            startingWith: recommend(last.map { [[$0]] } ?? [])
        )
    }

    private func check(
        _ result: Recommendation?, _ title: String?, _ reason: String? = nil,
        unit: WeightUnit = .lb, line: UInt = #line
    ) {
        XCTAssertEqual(result?.title(unit: unit, locale: english), title, line: line)
        if let reason {
            XCTAssertEqual(result?.reasonText(unit: unit, locale: english), reason, line: line)
        }
    }

    func testFirstWorkoutHasNoWeight() {
        check(recommend([]), nil, "First time: pick a weight you can lift 6–8 times")
        check(recommend([[]]), nil, "First time: pick a weight you can lift 6–8 times")
    }

    func testRepsDecideTheNextWeight() {
        check(recommend([[(135, 1)]]), "Use 115 lb", "Only 1 rep at 135 lb")
        check(recommend([[(135, 5)]]), "Use 130 lb", "Only 5 reps at 135 lb")
        check(recommend([[(135, 6)]]), "Stay at 135 lb", "6 reps at 135 lb last time")
        check(recommend([[(135, 8)]]), "Stay at 135 lb", "8 reps at 135 lb last time")
        check(recommend([[(135, 9)]]), "Use 140 lb", "Hit 9 reps at 135 lb")
    }

    /// Checks the suggestion after one set with each number of reps.
    private func checkJumps(
        from weight: Double, _ kind: LoadKind, unit: WeightUnit = .lb,
        _ expected: KeyValuePairs<Int, String>, line: UInt = #line
    ) {
        for (reps, use) in expected {
            check(
                recommend([[(weight, reps)]], unit: unit, kind: kind), "Use \(use)", unit: unit,
                line: line
            )
        }
    }

    func testMoreRepsMeanABiggerJump() {
        checkJumps(from: 135, .standard, [
            9: "140 lb", 10: "145 lb", 12: "150 lb", 15: "165 lb", 20: "170 lb", 100: "170 lb",
            5: "130 lb", 3: "125 lb",
        ])
        checkJumps(from: 30, .dumbbell, [
            9: "35 lb", 10: "35 lb", 12: "35 lb", 15: "35 lb", 20: "40 lb", 5: "25 lb", 1: "25 lb",
        ])
        // Odd weights still land on real dumbbells.
        checkJumps(from: 42, .dumbbell, [9: "45 lb", 15: "50 lb", 1: "35 lb"])
        checkJumps(from: 60, .standard, unit: .kg, [9: "62.5 kg", 15: "72.5 kg", 3: "55 kg"])
    }

    func testBigLegLiftsJumpFurther() {
        checkJumps(from: 225, .heavyLegs, [
            9: "235 lb", 10: "245 lb", 12: "265 lb", 20: "295 lb", 5: "215 lb", 3: "195 lb",
        ])
        checkJumps(from: 360, .heavyLegs, [
            9: "370 lb", 10: "390 lb", 12: "420 lb", 20: "470 lb",
        ])
        checkJumps(from: 100, .heavyLegs, unit: .kg, [9: "105 kg", 12: "115 kg", 20: "130 kg"])
        check(
            nextSet(after: [(225, 12)], last: (225, 7), kind: .heavyLegs), "Next set: use 265 lb"
        )
        check(recommend([[(10, 3)]], kind: .heavyLegs), "Stay at 10 lb")
    }

    func testKindsOfExercise() {
        let expected: [(LoadKind, [String])] = [
            (.heavyLegs, [
                "Barbell Squat", "Leg Press", "Romanian Deadlift", "Barbell Hip Thrust",
                "Smith Machine Squat", "Trap Bar Deadlift", "My squat", "deadlift", "Leg press machine",
            ]),
            (.dumbbell, [
                "Dumbbell Squat", "Dumbbell Shoulder Press", "Shoulder Press", "My dumbbell squat",
            ]),
            (.standard, [
                "Leg Extensions", "Lying Leg Curls", "Calf Press On The Leg Press Machine",
                "Overhead Squat", "Goblet Squat", "Barbell Shoulder Press", "Chest machine",
            ]),
        ]
        for (kind, names) in expected {
            for name in names {
                let equipment = ExerciseLibrary.bundled.exercise(named: name)?.equipment
                XCTAssertEqual(LoadKind(name: name, equipment: equipment), kind, name)
            }
        }
    }

    func testKilogramsUseTheirOwnStep() {
        check(recommend([[(60, 9)]], unit: .kg), "Use 62.5 kg", "Hit 9 reps at 60 kg", unit: .kg)
        check(recommend([[(60, 5)]], unit: .kg), "Use 57.5 kg", unit: .kg)
    }

    func testDumbbellsLandOnWholeSteps() {
        check(recommend([[(12, 9)]], kind: .dumbbell), "Use 15 lb")
        check(recommend([[(12, 5)]], kind: .dumbbell), "Use 10 lb")
        check(recommend([[(42, 9)]], kind: .dumbbell), "Use 45 lb")
        // Even when staying, an odd weight moves to the nearest real dumbbell.
        check(recommend([[(47, 8)]], kind: .dumbbell), "Use 45 lb", "8 reps at 47 lb last time")
        check(recommend([[(48, 8)]], kind: .dumbbell), "Use 50 lb")
        check(nextSet(after: [(47, 8)], last: (42, 9), kind: .dumbbell), "Next set: use 45 lb")
        check(recommend([[(4, 5)]], kind: .dumbbell), "Stay at 4 lb")
        check(recommend([[(2, 7)]], kind: .dumbbell), "Stay at 2 lb")
        check(recommend([[(11, 9)]], unit: .kg, kind: .dumbbell), "Use 12.5 kg", unit: .kg)
        check(nextSet(after: [(12, 9)], last: (12, 7), kind: .dumbbell), "Next set: use 15 lb")
        // Whole steps stay whole at every size, despite converting to kilograms.
        for weight in stride(from: 10.0, through: 150, by: 5) {
            check(recommend([[(weight, 9)]], kind: .dumbbell), "Use \(Int(weight) + 5) lb")
            check(recommend([[(weight, 5)]], kind: .dumbbell), "Use \(Int(weight) - 5) lb")
            check(recommend([[(weight, 7)]], kind: .dumbbell), "Stay at \(Int(weight)) lb")
        }
        // Other equipment just adds a step.
        check(recommend([[(12, 9)]]), "Use 17 lb")
    }

    func testFirstSetDecidesEvenWhenLaterSetsFail() {
        check(recommend([[(100, 9), (100, 8), (100, 7)]]), "Use 105 lb")
        check(recommend([[(100, 5), (100, 5), (100, 4)]]), "Use 95 lb")
        check(recommend([[(100, 7), (100, 6), (100, 5)]]), "Stay at 100 lb")
    }

    func testTheHeaviestWeightDecides() {
        check(recommend([[(45, 12), (95, 5), (135, 7), (115, 12)]]), "Stay at 135 lb")
    }

    func testCustomRanges() {
        let range = RepRange(low: 10, high: 15)
        check(recommend([[(50, 9)]], range: range), "Use 45 lb")
        check(recommend([[(50, 15)]], range: range), "Stay at 50 lb")
        check(recommend([[(50, 16)]], range: range), "Use 55 lb")
        // With a low of 1, no completed set can be below the range.
        check(recommend([[(50, 1)]], range: RepRange(low: 1, high: 3)), "Stay at 50 lb")
    }

    func testLongBreakStartsAtThreeWeeks() {
        check(recommend([[(200, 7)]], newestDaysAgo: 20), "Stay at 200 lb")
        check(
            recommend([[(200, 7)]], newestDaysAgo: 21), "Use 180 lb",
            "21 days since last time → ease back in"
        )
        // It wins over going heavier.
        check(recommend([[(135, 12)]], newestDaysAgo: 40), "Use 120 lb")
    }

    func testDoingItInAnotherWorkoutIsNotABreak() {
        check(recommend([[(200, 7)]], newestDaysAgo: 30, lastDoneDaysAgo: 3), "Stay at 200 lb")
    }

    func testPlateauNeedsThreeWorkoutsWithoutProgress() {
        check(
            recommend([[(100, 7)], [(100, 6)], [(100, 7)]]), "Use 90 lb",
            "No progress in 3 workouts at 100 lb → go lighter, then build up"
        )
        check(recommend([[(100, 7)], [(100, 7)]]), "Stay at 100 lb")
        check(recommend([[(100, 8)], [(100, 7)], [(100, 7)]]), "Stay at 100 lb")
        check(recommend([[(100, 7)], [(100, 8)], [(100, 7)]]), "Stay at 100 lb")
        check(recommend([[(100, 7)], [(100, 7)], [(95, 9)]]), "Stay at 100 lb")
        // The first workout after a deload.
        check(recommend([[(90, 7)], [(100, 7)], [(100, 7)], [(100, 7)]]), "Stay at 90 lb")
    }

    func testLeavingTheRangeWinsOverAPlateau() {
        check(recommend([[(100, 9)], [(100, 9)], [(100, 9)]]), "Use 105 lb")
        check(recommend([[(100, 5)], [(100, 5)], [(100, 5)]]), "Use 95 lb")
    }

    func testNoAddedWeightMeansNoSuggestion() {
        XCTAssertNil(recommend([[(0, 12)]]))
        XCTAssertNil(recommend([[(0, 3)]], newestDaysAgo: 30))
        XCTAssertNil(nextSet(after: [(0, 12)], last: (0, 12)))
    }

    func testVeryLightWeightsAreNeverReducedToNothing() {
        check(recommend([[(5, 4)]]), "Stay at 5 lb")
        check(recommend([[(5, 7)]], newestDaysAgo: 30), "Use 5 lb")
        check(recommend([[(5, 7)], [(5, 7)], [(5, 7)]]), "Stay at 5 lb")
    }

    // MARK: Next set

    func testASetJustDoneDecidesTheNextOne() {
        check(
            nextSet(after: [(135, 9)], last: (135, 7)), "Next set: use 140 lb",
            "Hit 9 reps at 135 lb"
        )
        check(
            nextSet(after: [(135, 7)], last: (135, 7)), "Next set: stay at 135 lb",
            "Did 7 reps at 135 lb"
        )
        check(
            nextSet(after: [(135, 5)], last: (135, 7)), "Next set: use 130 lb",
            "Only 5 reps at 135 lb"
        )
        // Nothing done yet.
        check(nextSet(after: [], last: (135, 9)), "Use 140 lb")
    }

    func testTheLatestSetWinsAndCanKeepGoingUpOrDown() {
        check(nextSet(after: [(135, 9), (140, 9)], last: (135, 7)), "Next set: use 145 lb")
        check(nextSet(after: [(135, 9), (140, 6)], last: (135, 7)), "Next set: stay at 140 lb")
        check(nextSet(after: [(135, 5), (130, 5)], last: (135, 7)), "Next set: use 125 lb")
    }

    func testEverySetDoneCountsWhateverItsWeight() {
        check(nextSet(after: [(95, 10)], last: (135, 9)), "Next set: use 100 lb")
        check(nextSet(after: [(135, 7), (115, 12)], last: (135, 7)), "Next set: use 130 lb")
    }

    func testNextSetWorksTheFirstTime() {
        check(nextSet(after: [(45, 12)], last: nil), "Next set: use 50 lb")
    }

    func testExplanationUsesTheChosenNumbers() {
        XCTAssertTrue(RepRange.standard.explanation.contains("Do 9 or more"))
        XCTAssertTrue(RepRange.standard.explanation.contains("Do 5 or fewer"))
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
