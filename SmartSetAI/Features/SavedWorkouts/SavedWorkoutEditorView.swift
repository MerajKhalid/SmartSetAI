import SwiftUI

struct SavedWorkoutEditorView: View {
    @State private var viewModel: SavedWorkoutEditorViewModel
    @State private var isAddingExercise = false
    @State private var replacing: ReplaceRequest?
    @State private var replacement: (old: String, new: String)?
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss
    private let onSaved: () -> Void

    init(
        repository: any WorkoutRepository, editing workout: SavedWorkoutSummary? = nil,
        startingWith starter: StarterWorkout? = nil,
        onSaved: @escaping () -> Void
    ) {
        _viewModel = State(
            initialValue: SavedWorkoutEditorViewModel(
                repository: repository, editing: workout, startingWith: starter
            )
        )
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Such as Push Day", text: $viewModel.name)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("workoutNameField")
                }
                Section {
                    ForEach($viewModel.exercises, id: \.name) { $exercise in
                        VStack(alignment: .leading) {
                            Stepper(value: $exercise.setCount, in: 1...20) {
                                VStack(alignment: .leading) {
                                    Text(exercise.name)
                                    Text("^[\(exercise.setCount) set](inflect: true)")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            HStack {
                                if let missing = viewModel.missingEquipment(
                                    for: exercise, available: available
                                ) {
                                    NeedsEquipmentLabel(equipment: missing)
                                }
                                Spacer()
                                ReplaceMenu(
                                    exerciseName: exercise.name, onChoose: chooseReplacement
                                )
                            }
                        }
                    }
                    .onDelete { viewModel.exercises.remove(atOffsets: $0) }
                    .onMove { viewModel.exercises.move(fromOffsets: $0, toOffset: $1) }
                    Button("Add Exercise", systemImage: "plus") {
                        viewModel.exerciseFilters.startNextSearch()
                        isAddingExercise = true
                    }
                } header: {
                    Text("Exercises")
                } footer: {
                    Text("Swipe to remove an exercise. Touch and hold to reorder.")
                }
            }
            .navigationTitle(viewModel.isNew ? "Create Workout" : "Edit Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.save() {
                            onSaved()
                            dismiss()
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .sheet(isPresented: $isAddingExercise) {
                AddExerciseView(
                    savedNames: viewModel.exerciseNames,
                    alreadyAdded: viewModel.exercises.map(\.name),
                    filters: viewModel.exerciseFilters
                ) {
                    viewModel.addExercise(named: $0)
                }
            }
            .sheet(item: $replacing, onDismiss: replaceExercise) { request in
                ReplaceExerciseView(
                    request: request, savedNames: viewModel.exerciseNames,
                    alreadyAdded: viewModel.exercises.map(\.name),
                    filters: viewModel.exerciseFilters
                ) {
                    replacement = (request.exerciseName, $0)
                }
            }
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
        }
    }

    private func chooseReplacement(_ request: ReplaceRequest) {
        viewModel.exerciseFilters.startNextSearch()
        replacing = request
    }

    /// Runs once the sheet has closed, because an error alert can't appear while it's open.
    private func replaceExercise() {
        guard let replacement else { return }
        viewModel.replaceExercise(named: replacement.old, with: replacement.new)
        self.replacement = nil
    }
}
