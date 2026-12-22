import XCTest
@testable import SmartSetAI

@MainActor
final class ExerciseLibraryTests: XCTestCase {
    private func make(
        _ name: String, _ equipment: Equipment = .barbell, _ muscle: Muscle = .chest,
        force: String? = "push", mechanic: String? = "compound", secondary: [Muscle] = [],
        level: String = "beginner"
    ) -> LibraryExercise {
        LibraryExercise(
            id: name, name: name, category: "strength", level: level, force: force,
            mechanic: mechanic, equipment: equipment, primaryMuscles: [muscle],
            secondaryMuscles: secondary, instructions: []
        )
    }

    private func names(_ exercises: [LibraryExercise]) -> [String] { exercises.map(\.name) }

    private lazy var small = ExerciseLibrary(exercises: [
        make("Barbell Squat", .barbell, .quadriceps),
        make("Goblet Squat", .kettlebells, .quadriceps),
        make("Barbell Bench Press"),
        make("Dumbbell Bench Press", .dumbbell),
    ])

    // MARK: Bundled file

    func testBundledFileLoadsWithoutStretchesOrCardio() {
        let exercises = ExerciseLibrary.bundled.exercises
        XCTAssertEqual(exercises.count, 741)
        XCTAssertFalse(exercises.contains { ["stretching", "cardio"].contains($0.category) })
        XCTAssertTrue(exercises.allSatisfy { !$0.primaryMuscles.isEmpty })
        XCTAssertEqual(Set(exercises.map(\.id)).count, exercises.count)
    }

    func testFindsByNameIgnoringCase() {
        XCTAssertEqual(small.exercise(named: " barbell SQUAT ")?.name, "Barbell Squat")
        XCTAssertNil(small.exercise(named: "Squat"))
    }

    // MARK: Search

    func testBlankSearchReturnsEverythingAToZ() {
        XCTAssertEqual(names(small.search("  ")), [
            "Barbell Bench Press", "Barbell Squat", "Dumbbell Bench Press", "Goblet Squat",
        ])
    }

    func testSearchIgnoresCaseAccentsAndWordOrder() {
        XCTAssertEqual(names(small.search("PRÉSS dumb")), ["Dumbbell Bench Press"])
        XCTAssertEqual(names(small.search("squat row")), [])
    }

    func testSearchAlsoMatchesTheMainMuscleAfterNameMatches() {
        XCTAssertEqual(
            names(small.search("chest press")), ["Barbell Bench Press", "Dumbbell Bench Press"]
        )
        let library = ExerciseLibrary(exercises: [make("Bench Press"), make("Machine Chest Press")])
        XCTAssertEqual(names(library.search("chest press")), ["Machine Chest Press", "Bench Press"])
    }

    func testExactNameComesFirst() {
        let library = ExerciseLibrary(exercises: [make("Barbell Hack Squat"), make("Barbell Squat")])
        XCTAssertEqual(
            names(library.search(" barbell squat ")), ["Barbell Squat", "Barbell Hack Squat"]
        )
    }

    func testFilters() {
        XCTAssertEqual(names(small.search(muscle: .quadriceps)), ["Barbell Squat", "Goblet Squat"])
        XCTAssertEqual(
            names(small.search(available: AvailableEquipment(missing: [.barbell]))),
            ["Dumbbell Bench Press", "Goblet Squat"]
        )
        XCTAssertEqual(
            names(small.search("squat", muscle: .quadriceps, available: .init(missing: [.kettlebells]))),
            ["Barbell Squat"]
        )
        XCTAssertEqual(small.search("bench", muscle: .quadriceps), [])
    }

    // MARK: Substitutes

    func testSubstitutesShareTheMuscleAndUseAvailableEquipment() {
        let bench = small.exercise(named: "Barbell Bench Press")!
        let noBarbell = AvailableEquipment(missing: [.barbell])
        XCTAssertEqual(
            names(small.substitutes(for: bench, available: noBarbell)), ["Dumbbell Bench Press"]
        )
        XCTAssertEqual(small.substitutes(
            for: bench, available: noBarbell, excluding: ["dumbbell bench press"]
        ), [])
        XCTAssertEqual(small.substitutes(
            for: bench, available: AvailableEquipment(missing: [.barbell, .dumbbell])
        ), [])
    }

    func testSubstitutesAreRankedBySimilarity() {
        let target = make("Bench Press", secondary: [.triceps, .shoulders])
        let library = ExerciseLibrary(exercises: [
            target,
            make("G", .cable, force: "pull", mechanic: "isolation", level: "expert"),
            make("F", .cable, mechanic: "isolation", level: "expert"),
            make("E", .cable, level: "expert"),
            make("D", .cable, secondary: [.triceps], level: "expert"),
            make("C", .cable, secondary: [.triceps]),
            make("Cable Bench Press", .cable, force: "pull", mechanic: "isolation"),
        ])
        // Six match, and only the best five are kept.
        XCTAssertEqual(
            names(library.substitutes(for: target, available: .everything)),
            ["Cable Bench Press", "C", "D", "E", "F"]
        )
    }

    func testTiedSubstitutesAreAToZ() {
        let target = make("Target")
        let library = ExerciseLibrary(exercises: [make("B"), target, make("A")])
        XCTAssertEqual(names(library.substitutes(for: target, available: .everything)), ["A", "B"])
    }

    func testRealBenchPressSuggestsDumbbells() throws {
        let library = ExerciseLibrary.bundled
        let bench = try XCTUnwrap(library.exercise(named: "Barbell Bench Press - Medium Grip"))
        let substitutes = library.substitutes(
            for: bench, available: AvailableEquipment(missing: [.barbell, .machine])
        )
        XCTAssertTrue(names(substitutes).prefix(2).contains("Dumbbell Bench Press"))
        XCTAssertFalse(substitutes.contains { [.barbell, .machine].contains($0.equipment) })
    }

    func testSimilarExercises() {
        let noBarbell = AvailableEquipment(missing: [.barbell])
        XCTAssertEqual(
            names(small.similar(to: "barbell bench press", available: noBarbell)),
            ["Dumbbell Bench Press"]
        )
        // Made up by the user, so it's matched by name.
        XCTAssertEqual(
            names(small.similar(to: "Squat", available: .everything, excluding: ["goblet squat"])),
            ["Barbell Squat"]
        )
        XCTAssertEqual(small.similar(to: "Zzz", available: .everything), [])
        let real = ExerciseLibrary.bundled.similar(to: "Barbell Squat", available: .everything)
        XCTAssertEqual(real.count, 10)
    }

    // MARK: Equipment setting

    func testEverythingIsAvailableByDefault() {
        let saved = AvailableEquipment(rawValue: "")
        XCTAssertEqual(saved, .everything)
        XCTAssertTrue(Equipment.allCases.allSatisfy { saved[$0] })
    }

    func testEquipmentSettingSurvivesSaving() {
        var available = AvailableEquipment.everything
        available[.barbell] = false
        available[.curlBar] = false
        available[.cable] = false
        available[.cable] = true
        let reloaded = AvailableEquipment(rawValue: available.rawValue)
        XCTAssertEqual(reloaded, available)
        XCTAssertFalse(reloaded[.barbell])
        XCTAssertFalse(reloaded[.curlBar])
        XCTAssertTrue(reloaded[.cable])
    }

    func testSelectingAndDeselectingAllEquipment() {
        var available = AvailableEquipment.everything
        XCTAssertEqual(available.owned, Set(Equipment.ownable))
        available.owned = []
        XCTAssertEqual(Equipment.allCases.filter { available[$0] }, [.bodyOnly])
        available.owned = [.dumbbell, .bands]
        XCTAssertEqual(AvailableEquipment(rawValue: available.rawValue).owned, [.dumbbell, .bands])
        available.owned = Set(Equipment.ownable)
        XCTAssertEqual(available, .everything)
    }

    func testExplainsWhatIsHidden() {
        XCTAssertEqual(
            AvailableEquipment.everything.hidesText,
            "Everything is checked in My Equipment, so this hides nothing."
        )
        XCTAssertEqual(
            AvailableEquipment(missing: [.cable, .barbell]).hidesText,
            "Hides exercises that need: Barbell, Cable machine"
        )
        XCTAssertEqual(
            AvailableEquipment(missing: Set(Equipment.ownable)).hidesText,
            "Hides exercises that need any of the 11 types you haven't checked."
        )
    }

    func testListsEveryMuscle() {
        XCTAssertEqual(make("A").musclesText, "Chest")
        XCTAssertEqual(
            make("A", secondary: [.shoulders, .triceps]).musclesText,
            "Chest, also shoulders and triceps"
        )
    }

    func testBodyWeightIsAlwaysAvailable() {
        var available = AvailableEquipment(missing: [.bodyOnly])
        available[.bodyOnly] = false
        XCTAssertTrue(available[.bodyOnly])
        XCTAssertTrue(AvailableEquipment(rawValue: "body only")[.bodyOnly])
    }
}
