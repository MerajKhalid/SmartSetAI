import SwiftUI

struct AddExerciseView: View {
    @State private var viewModel: AddExerciseViewModel
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss
    private let onAdd: (String) -> Void

    /// - Parameters:
    ///   - savedNames: Every exercise the user has used before.
    ///   - alreadyAdded: Exercises in this workout, which aren't suggested as substitutes.
    init(savedNames: [String], alreadyAdded: [String], onAdd: @escaping (String) -> Void) {
        _viewModel = State(initialValue: AddExerciseViewModel(
            savedNames: savedNames, alreadyAdded: alreadyAdded
        ))
        self.onAdd = onAdd
    }

    var body: some View {
        let saved = viewModel.savedResults(available: available)
        let library = viewModel.libraryResults(available: available)
        NavigationStack {
            Form {
                Section {
                    TextField("Exercise name", text: Bindable(viewModel.filters).searchText)
                        .textInputAutocapitalization(.words)
                    Button("Add") { pick(viewModel.typedName) }
                        .disabled(viewModel.typedName.isEmpty)
                } footer: {
                    Text("Search below, or type any name to add your own.")
                }
                LibraryFilters(viewModel: viewModel.filters)
                if !saved.isEmpty {
                    Section("Your exercises") {
                        ForEach(saved, id: \.self) { name in
                            Button(name) { pick(name) }
                        }
                    }
                }
                if !library.isEmpty {
                    Section("Library") {
                        ForEach(library) { exercise in
                            Button { pick(exercise.name) } label: {
                                LibraryExerciseRow(exercise: exercise, available: available)
                            }
                            .tint(.primary)
                        }
                    }
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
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
                Button("Add Anyway") { add(exercise.name) }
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

    private func pick(_ name: String) {
        if viewModel.pick(name, available: available) { add(name) }
    }

    private func add(_ name: String) {
        onAdd(name)
        dismiss()
    }
}
