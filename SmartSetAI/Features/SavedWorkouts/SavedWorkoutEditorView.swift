import SwiftUI

struct SavedWorkoutEditorView: View {
    @State private var viewModel: SavedWorkoutEditorViewModel
    @State private var isAddingExercise = false
    @State private var swapping: SwapRequest?
    @State private var replacement: (old: String, new: String)?
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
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
                Section {
                    TextField("Such as Push Day", text: $viewModel.name)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Workout name")
                        .accessibilityIdentifier("workoutNameField")
                } header: {
                    SectionHeader("Name")
                }
                .listRowBackground(Color.surface)
                Section {
                    ForEach($viewModel.exercises, id: \.name) { $exercise in
                        VStack(alignment: .leading) {
                            Stepper(value: $exercise.setCount, in: 1...20) {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(exercise.name).font(.headline)
                                    StatBlock(
                                        value: exercise.setCount.formatted(),
                                        label: exercise.setCount == 1 ? "set" : "sets", font: .figure
                                    )
                                    .fixedSize()
                                }
                            }
                            // Side by side, large words would break apart.
                            let layout = typeSize.isAccessibilitySize
                                ? AnyLayout(VStackLayout(alignment: .leading))
                                : AnyLayout(HStackLayout())
                            layout {
                                if let missing = viewModel.missingEquipment(
                                    for: exercise, available: available
                                ) {
                                    NeedsEquipmentLabel(equipment: missing)
                                }
                                SwapMenu(
                                    exerciseName: exercise.name, onChoose: chooseSwap
                                )
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: typeSize.isAccessibilitySize ? .leading : .trailing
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
                    SectionHeader("Exercises")
                } footer: {
                    SectionFooter("Swipe to remove an exercise. Touch and hold to reorder.")
                }
                .listRowBackground(Color.surface)
            }
            .onBackdrop()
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
            .sheet(item: $swapping, onDismiss: swapExercise) { request in
                SwapExerciseView(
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

    private func chooseSwap(_ request: SwapRequest) {
        viewModel.exerciseFilters.startNextSearch()
        swapping = request
    }

    /// Runs once the sheet has closed, because an error alert can't appear while it's open.
    private func swapExercise() {
        guard let replacement else { return }
        viewModel.swapExercise(named: replacement.old, with: replacement.new)
        self.replacement = nil
    }
}
