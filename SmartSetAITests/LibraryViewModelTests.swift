import XCTest
@testable import SmartSetAI

@MainActor
final class LibraryViewModelTests: XCTestCase {
    private let bench = "Barbell Bench Press - Medium Grip"
    private let noBarbell = AvailableEquipment(missing: [.barbell])

    func testResultsUseTheTextAndFilters() {
        let viewModel = LibraryViewModel()
        XCTAssertEqual(viewModel.results(available: noBarbell).count, 741)
        XCTAssertFalse(viewModel.isFiltering)
        viewModel.searchText = "bench press"
        viewModel.muscle = .chest
        viewModel.equipment = [.barbell]
        XCTAssertTrue(viewModel.isFiltering)
        XCTAssertTrue(viewModel.results(available: noBarbell).contains { $0.name == bench })
        viewModel.onlyAvailable = true
        XCTAssertEqual(viewModel.results(available: noBarbell), [])
    }

    func testEquipmentText() {
        let viewModel = LibraryViewModel()
        XCTAssertEqual(viewModel.equipmentText, "Any")
        viewModel.equipment = [.dumbbell]
        XCTAssertEqual(viewModel.equipmentText, "Dumbbells")
        viewModel.equipment = [.dumbbell, .bands]
        XCTAssertEqual(viewModel.equipmentText, "2 selected")
    }

    // MARK: Hidden results

    func testHiddenResultsNeedASearchAndAnEquipmentFilter() {
        let viewModel = LibraryViewModel()
        func hidden() -> [String] { viewModel.hiddenResults(available: noBarbell).map(\.name) }
        viewModel.onlyAvailable = true
        XCTAssertEqual(hidden(), [])
        viewModel.searchText = "barbell squat"
        XCTAssertTrue(hidden().contains("Barbell Squat"))
        // Shown exercises are never repeated as hidden.
        let shown = viewModel.results(available: noBarbell).map(\.name)
        XCTAssertTrue(Set(shown).isDisjoint(with: hidden()))
        // The muscle filter still applies.
        viewModel.muscle = .biceps
        XCTAssertEqual(hidden(), [])
        viewModel.muscle = nil
        viewModel.onlyAvailable = false
        XCTAssertEqual(hidden(), [])
        viewModel.equipment = [.dumbbell]
        XCTAssertTrue(hidden().contains("Barbell Squat"))
    }

    func testChestPressFindsTheHiddenBarbellBenchPress() {
        let viewModel = LibraryViewModel()
        viewModel.onlyAvailable = true
        viewModel.searchText = "chest press"
        XCTAssertTrue(
            viewModel.results(available: noBarbell).contains { $0.name == "Dumbbell Bench Press" }
        )
        XCTAssertTrue(viewModel.hiddenResults(available: noBarbell).contains { $0.name == bench })
    }

    func testAlternativesRespectTheEquipmentFilterAndWhatIsOwned() throws {
        let viewModel = LibraryViewModel()
        let squat = try XCTUnwrap(viewModel.library.exercise(named: "Barbell Squat"))
        viewModel.equipment = [.dumbbell, .barbell]
        let options = viewModel.alternatives(to: squat, available: noBarbell)
        XCTAssertEqual(options.first?.name, "Dumbbell Squat")
        XCTAssertTrue(options.allSatisfy { $0.equipment == .dumbbell })
    }

    func testNextSearchKeepsOnlyTheEquipmentFilters() {
        let viewModel = LibraryViewModel()
        viewModel.searchText = "press"
        viewModel.muscle = .chest
        viewModel.equipment = [.dumbbell]
        viewModel.onlyAvailable = true
        viewModel.startNextSearch()
        XCTAssertEqual(viewModel.searchText, "")
        XCTAssertNil(viewModel.muscle)
        XCTAssertEqual(viewModel.equipment, [.dumbbell])
        XCTAssertTrue(viewModel.onlyAvailable)
    }

    func testCountsActiveFilters() {
        let viewModel = LibraryViewModel()
        XCTAssertEqual(viewModel.activeFilterCount, 0)
        viewModel.muscle = .chest
        viewModel.equipment = [.dumbbell, .bands]
        viewModel.onlyAvailable = true
        XCTAssertEqual(viewModel.activeFilterCount, 3)
    }

    func testAddingUsesHiddenResults() throws {
        let viewModel = AddExerciseViewModel(savedNames: [], alreadyAdded: ["Dumbbell Squat"])
        viewModel.filters.onlyAvailable = true
        viewModel.filters.searchText = "barbell squat"
        // It's listed as hidden, so it isn't offered as the user's own exercise.
        XCTAssertNil(viewModel.customName(available: noBarbell))
        let squat = try XCTUnwrap(viewModel.filters.library.exercise(named: "Barbell Squat"))
        let options = viewModel.alternatives(to: squat, available: noBarbell)
        XCTAssertFalse(options.isEmpty)
        XCTAssertFalse(options.contains { $0.name == "Dumbbell Squat" })
    }

    // MARK: Adding an exercise

    func testSavedExercisesAreNotRepeatedInTheLibrary() {
        let viewModel = AddExerciseViewModel(
            savedNames: [bench.lowercased(), "My Bench"], alreadyAdded: []
        )
        viewModel.filters.searchText = " bench "
        XCTAssertEqual(
            viewModel.savedResults(available: .everything), [bench.lowercased(), "My Bench"]
        )
        let library = viewModel.libraryResults(available: .everything).map(\.name)
        XCTAssertFalse(library.contains(bench))
        XCTAssertTrue(library.contains("Dumbbell Bench Press"))
    }

    func testCustomNameIsOfferedOnlyWhenNotAlreadyListed() {
        let viewModel = AddExerciseViewModel(savedNames: ["My Bench"], alreadyAdded: [])
        func custom(_ text: String) -> String? {
            viewModel.filters.searchText = text
            return viewModel.customName(available: .everything)
        }
        XCTAssertNil(custom("  "))
        XCTAssertNil(custom("my bench"))
        XCTAssertNil(custom(bench.lowercased()))
        XCTAssertEqual(custom(" Bench "), "Bench")
    }

    func testFiltersHideExercisesTheUserMadeUp() {
        let viewModel = AddExerciseViewModel(savedNames: [bench, "My Bench"], alreadyAdded: [])
        viewModel.filters.muscle = .chest
        XCTAssertEqual(viewModel.savedResults(available: .everything), [bench])
        viewModel.filters.muscle = .calves
        XCTAssertEqual(viewModel.savedResults(available: .everything), [])
    }

    func testPickingAnUnavailableExerciseAsksFirst() throws {
        let viewModel = AddExerciseViewModel(
            savedNames: [], alreadyAdded: ["Dumbbell Bench Press"]
        )
        XCTAssertTrue(viewModel.pick("My Bench", available: noBarbell))
        XCTAssertTrue(viewModel.pick(bench, available: .everything))
        XCTAssertNil(viewModel.unavailablePick)

        XCTAssertFalse(viewModel.pick(bench, available: noBarbell))
        let picked = try XCTUnwrap(viewModel.unavailablePick)
        XCTAssertEqual(picked.name, bench)
        let options = viewModel.substitutes(for: picked, available: noBarbell)
        XCTAssertFalse(options.isEmpty)
        XCTAssertFalse(options.contains { $0.name == "Dumbbell Bench Press" })
    }
}
