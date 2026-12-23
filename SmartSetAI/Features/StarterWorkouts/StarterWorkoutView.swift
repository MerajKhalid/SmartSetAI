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
                Button("Start Workout", systemImage: "play.fill") {
                    if let link = viewModel.start() { onStart(link) }
                }
                .buttonStyle(.primary)
                .disabled(!viewModel.canStart)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                Button("Customize First", systemImage: "pencil") { isCustomizing = true }
                    .listRowBackground(Color.surface)
            } footer: {
                if !viewModel.canStart {
                    Text("Finish your current workout before starting another.")
                } else if viewModel.isSaved {
                    Text("You already have a saved workout with this name, so Start uses yours.")
                } else {
                    Text("Starting it also adds it to your saved workouts.")
                }
            }
            Section("Exercises") {
                ForEach(viewModel.workout.exercises, id: \.name) { exercise in
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent(exercise.name) {
                            Text("^[\(exercise.setCount) set](inflect: true)")
                        }
                        if let missing = viewModel.missingEquipment(
                            for: exercise, available: available
                        ) {
                            NeedsEquipmentLabel(equipment: missing)
                        }
                    }
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Backdrop())
        .navigationTitle(viewModel.workout.name)
        .sheet(isPresented: $isCustomizing) {
            SavedWorkoutEditorView(
                repository: repository, startingWith: viewModel.workout, onSaved: onSaved
            )
        }
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
    }
}
