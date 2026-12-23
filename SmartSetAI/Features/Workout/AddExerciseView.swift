import SwiftUI

struct AddExerciseView: View {
    @State private var viewModel: AddExerciseViewModel
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss
    private let isSwapping: Bool
    private let onAdd: (String) -> Void

    /// - Parameters:
    ///   - savedNames: Every exercise the user has used before.
    ///   - alreadyAdded: Exercises in this workout, which aren't suggested as substitutes.
    ///   - filters: Owned by the workout's screen, so they last until that screen closes.
    ///   - isSwapping: Changes the wording for swapping an exercise instead of adding one.
    init(
        savedNames: [String], alreadyAdded: [String], filters: LibraryViewModel,
        isSwapping: Bool = false, onAdd: @escaping (String) -> Void
    ) {
        _viewModel = State(initialValue: AddExerciseViewModel(
            savedNames: savedNames, alreadyAdded: alreadyAdded, filters: filters
        ))
        self.isSwapping = isSwapping
        self.onAdd = onAdd
    }

    var body: some View {
        let saved = viewModel.savedResults(available: available)
        let library = viewModel.libraryResults(available: available)
        NavigationStack {
            Form {
                Group {
                    if let custom = viewModel.customName(available: available) {
                        Section {
                            Button("\(verb) “\(custom)”", systemImage: "plus") { pick(custom) }
                        } footer: {
                            SectionFooter("Creates it as your own exercise.")
                        }
                    }
                    // Folded away so that search results stay visible above the keyboard.
                    DisclosureGroup(filtersTitle) { LibraryFilters(viewModel: viewModel.filters) }
                    if !saved.isEmpty {
                        Section {
                            ForEach(saved, id: \.self) { name in
                                Button(name) { pick(name) }
                            }
                        } header: {
                            SectionHeader("Your exercises")
                        }
                    }
                    if !library.isEmpty {
                        Section {
                            ForEach(library) { exercise in
                                Button { pick(exercise.name) } label: {
                                    LibraryExerciseRow(exercise: exercise, available: available)
                                }
                                .tint(.primary)
                            }
                        } header: {
                            SectionHeader("Library")
                        }
                    }
                    HiddenResultsSection(
                        exercises: viewModel.filters.hiddenResults(available: available),
                        alternatives: { viewModel.alternatives(to: $0, available: available) }
                    ) { alternative in
                        Button { add(alternative.name) } label: {
                            LibraryExerciseRow(exercise: alternative, available: available)
                        }
                        .tint(.primary)
                    } original: { exercise in
                        Button("\(verb) \(exercise.name) Anyway") { add(exercise.name) }
                    }
                }
                .listRowBackground(Color.surface)
            }
            .onBackdrop()
            .navigationTitle(isSwapping ? "Swap Exercise" : "Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: Bindable(viewModel.filters).searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search or type your own"
            )
            .textInputAutocapitalization(.words)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert(
                viewModel.unavailablePick?.equipment.needsText ?? "",
                isPresented: Binding(
                    get: { viewModel.unavailablePick != nil },
                    set: { if !$0 { viewModel.unavailablePick = nil } }
                ),
                presenting: viewModel.unavailablePick
            ) { exercise in
                ForEach(viewModel.substitutes(for: exercise, available: available)) { option in
                    Button(option.name) { add(option.name) }
                }
                Button("\(verb) Anyway") { add(exercise.name) }
                Button("Cancel", role: .cancel) {}
            } message: { exercise in
                Text(
                    viewModel.substitutes(for: exercise, available: available).isEmpty
                        ? "Nothing similar works with the equipment you have."
                        : "You can do one of these instead of \(exercise.name)."
                )
            }
        }
    }

    private var verb: String { isSwapping ? "Use" : "Add" }

    private var filtersTitle: String {
        let count = viewModel.filters.activeFilterCount
        return count == 0 ? "Filters" : "Filters (\(count) on)"
    }

    private func pick(_ name: String) {
        if viewModel.pick(name, available: available) { add(name) }
    }

    private func add(_ name: String) {
        onAdd(name)
        dismiss()
    }
}
