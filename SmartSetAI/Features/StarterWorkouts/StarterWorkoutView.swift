import SwiftUI

struct StarterWorkoutView: View {
    @State private var viewModel: StarterWorkoutViewModel
    @State private var isCustomizing = false
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    private let repository: any WorkoutRepository
    private let onStart: (WorkoutLink) -> Void
    private let onSaved: () -> Void

    init(
        repository: any WorkoutRepository, workout: StarterWorkout,
        onStart: @escaping (WorkoutLink) -> Void, onSaved: @escaping () -> Void
    ) {
        self.repository = repository
        self.onStart = onStart
        self.onSaved = onSaved
        _viewModel = State(
            initialValue: StarterWorkoutViewModel(repository: repository, workout: workout)
        )
    }

    var body: some View {
        List {
            Section {
                StartCard(
                    exercises: viewModel.workout.exercises, canStart: viewModel.canStart,
                    note: viewModel.isSaved
                        ? "You already have a saved workout with this name, so Start uses yours."
                        : "Starting it also adds it to your saved workouts.",
                    onStart: start
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section {
                Button("Customize First", systemImage: "pencil") { isCustomizing = true }
                    .buttonStyle(.secondary)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section {
                ForEach(viewModel.workout.exercises, id: \.name) { exercise in
                    PlannedExerciseRow(
                        exercise: exercise,
                        missing: viewModel.missingEquipment(for: exercise, available: available)
                    )
                }
            } header: {
                SectionHeader("Exercises")
            }
            .listRowBackground(Color.surface)
        }
        .listSectionSpacing(Theme.Space.l)
        .contentMargins(.top, Theme.Space.s, for: .scrollContent)
        .onBackdrop()
        .navigationTitle(viewModel.workout.name)
        .sheet(isPresented: $isCustomizing) {
            SavedWorkoutEditorView(
                repository: repository, startingWith: viewModel.workout, onSaved: onSaved
            )
        }
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
    }

    private func start() {
        if let link = viewModel.start() { onStart(link) }
    }
}
