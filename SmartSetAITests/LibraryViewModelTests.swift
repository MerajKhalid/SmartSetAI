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
