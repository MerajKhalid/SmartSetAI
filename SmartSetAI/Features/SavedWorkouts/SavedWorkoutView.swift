import SwiftUI

struct SavedWorkoutView: View {
    @State private var viewModel: SavedWorkoutViewModel
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @Environment(\.dismiss) private var dismiss
    private let repository: any WorkoutRepository
    private let onStart: (WorkoutLink) -> Void

    init(
        repository: any WorkoutRepository, link: SavedWorkoutLink,
        onStart: @escaping (WorkoutLink) -> Void
    ) {
        self.repository = repository
        self.onStart = onStart
        _viewModel = State(initialValue: SavedWorkoutViewModel(repository: repository, link: link))
    }

    var body: some View {
        List {
            Section {
                StartCard(
                    exercises: viewModel.workout?.exercises ?? [], canStart: viewModel.canStart,
                    onStart: start
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            Section {
                ForEach(viewModel.workout?.exercises ?? [], id: \.name) {
                    PlannedExerciseRow(exercise: $0)
                }
            } header: {
                SectionHeader("Exercises")
            }
            .listRowBackground(Color.surface)
        }
        .contentMargins(.top, Theme.Space.s, for: .scrollContent)
        .onBackdrop()
        .navigationTitle(viewModel.workout?.name ?? "")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    isConfirmingDelete = true
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { isEditing = true }
            }
        }
        .sheet(isPresented: $isEditing) {
            SavedWorkoutEditorView(repository: repository, editing: viewModel.workout) {
                viewModel.load()
            }
        }
        .alert("Delete this saved workout?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive) { viewModel.delete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Times you've already done it will stay in History.")
        }
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
        .onChange(of: viewModel.isGone) { _, isGone in
            if isGone { dismiss() }
        }
    }

    private func start() {
        if let link = viewModel.start() { onStart(link) }
    }
}
