import SwiftUI

/// A choice made from an exercise's Swap menu.
struct SwapRequest: Identifiable {
    enum Source { case similar, all }

    let exerciseName: String
    let source: Source

    var id: String { exerciseName }
}

/// Lets the user choose how to find a replacement for an exercise.
struct SwapMenu: View {
    let exerciseName: String
    /// Shown instead of the choices when the exercise can't be swapped.
    var blockedReason: String?
    let onChoose: (SwapRequest) -> Void

    var body: some View {
        Menu("Swap") {
            if let blockedReason {
                Text(blockedReason)
            } else {
                Button("Find Similar", systemImage: "arrow.triangle.2.circlepath") {
                    onChoose(SwapRequest(exerciseName: exerciseName, source: .similar))
                }
                Button("Browse All", systemImage: "magnifyingglass") {
                    onChoose(SwapRequest(exerciseName: exerciseName, source: .all))
                }
            }
        }
        .accessibilityLabel("Swap \(exerciseName)")
    }
}

/// Finds a replacement, either from similar exercises or from everything.
struct SwapExerciseView: View {
    let exerciseName: String
    let savedNames: [String]
    let alreadyAdded: [String]
    let filters: LibraryViewModel
    let onSwap: (String) -> Void

    @State private var source: SwapRequest.Source
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss

    init(
        request: SwapRequest, savedNames: [String], alreadyAdded: [String],
        filters: LibraryViewModel, onSwap: @escaping (String) -> Void
    ) {
        exerciseName = request.exerciseName
        self.savedNames = savedNames
        self.alreadyAdded = alreadyAdded
        self.filters = filters
        self.onSwap = onSwap
        _source = State(initialValue: request.source)
    }

    var body: some View {
        switch source {
        case .similar:
            similar
        case .all:
            AddExerciseView(
                savedNames: savedNames, alreadyAdded: alreadyAdded, filters: filters,
                isSwapping: true, onAdd: onSwap
            )
        }
    }

    private var similar: some View {
        let options = filters.library.similar(
            to: exerciseName, available: available, excluding: alreadyAdded
        )
        return NavigationStack {
            List {
                Section {
                    ForEach(options) { option in
                        Button {
                            onSwap(option.name)
                            dismiss()
                        } label: {
                            LibraryExerciseRow(exercise: option, available: available)
                        }
                        .tint(.primary)
                    }
                    if options.isEmpty {
                        Text("Nothing similar found").foregroundStyle(.secondary)
                    }
                } header: {
                    SectionHeader("Instead of \(exerciseName)")
                } footer: {
                    SectionFooter("Only shows exercises you have the equipment for.")
                }
                .listRowBackground(Color.surface)
                Button("Browse All", systemImage: "magnifyingglass") { source = .all }
                    .listRowBackground(Color.surface)
            }
            .onBackdrop()
            .navigationTitle("Similar Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
