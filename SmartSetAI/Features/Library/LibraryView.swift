import SwiftUI

struct LibraryView: View {
    @State private var viewModel = LibraryViewModel()
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        let results = viewModel.results(available: available)
        let hidden = viewModel.hiddenResults(available: available)
        NavigationStack {
            List {
                Group {
                    LibraryFilters(viewModel: viewModel)
                    if !results.isEmpty {
                        Section {
                            ForEach(results) { exercise in
                                NavigationLink(value: exercise) {
                                    LibraryExerciseRow(exercise: exercise, available: available)
                                }
                            }
                        } header: {
                            SectionHeader("^[\(results.count) exercise](inflect: true)")
                        }
                    } else if hidden.isEmpty {
                        Text("No exercises found").foregroundStyle(.secondary)
                    }
                    HiddenResultsSection(
                        exercises: hidden,
                        alternatives: { viewModel.alternatives(to: $0, available: available) }
                    ) { alternative in
                        NavigationLink(value: alternative) {
                            LibraryExerciseRow(exercise: alternative, available: available)
                        }
                    } original: { exercise in
                        NavigationLink("View \(exercise.name)", value: exercise)
                    }
                }
                .listRowBackground(Color.surface)
            }
            .onBackdrop()
            .screenTitle("Library", symbol: Image(systemName: "books.vertical.fill"))
            .navigationDestination(for: LibraryExercise.self) {
                LibraryExerciseView(exercise: $0, library: viewModel.library)
            }
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises"
            )
        }
    }
}
