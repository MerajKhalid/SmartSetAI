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
                Button("Start Workout", systemImage: "play.fill") {
                    if let link = viewModel.start() { onStart(link) }
                }
                .buttonStyle(.primary)
                .disabled(!viewModel.canStart)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                if !viewModel.canStart {
                    Text("Finish your current workout before starting another.")
                }
            }
            Section("Exercises") {
                ForEach(viewModel.workout?.exercises ?? [], id: \.name) { exercise in
                    LabeledContent(exercise.name) {
                        Text("^[\(exercise.setCount) set](inflect: true)")
                    }
                }
            }
            .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Backdrop())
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
}
