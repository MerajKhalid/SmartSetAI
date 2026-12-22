import SwiftUI

/// A choice made from an exercise's Replace menu.
struct ReplaceRequest: Identifiable {
    enum Source { case similar, all }

    let exerciseName: String
    let source: Source

    var id: String { exerciseName }
}

/// Lets the user choose how to find a replacement for an exercise.
struct ReplaceMenu: View {
    let exerciseName: String
    /// Shown instead of the choices when the exercise can't be replaced.
    var blockedReason: String?
    let onChoose: (ReplaceRequest) -> Void

    var body: some View {
        Menu("Replace") {
            if let blockedReason {
                Text(blockedReason)
            } else {
                Button("Find Similar", systemImage: "arrow.triangle.2.circlepath") {
                    onChoose(ReplaceRequest(exerciseName: exerciseName, source: .similar))
                }
                Button("Browse All", systemImage: "magnifyingglass") {
                    onChoose(ReplaceRequest(exerciseName: exerciseName, source: .all))
                }
            }
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Replace \(exerciseName)")
    }
}

/// Finds a replacement, either from similar exercises or from everything.
struct ReplaceExerciseView: View {
    let exerciseName: String
    let savedNames: [String]
    let alreadyAdded: [String]
    let filters: LibraryViewModel
    let onReplace: (String) -> Void

    @State private var source: ReplaceRequest.Source
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss

    init(
        request: ReplaceRequest, savedNames: [String], alreadyAdded: [String],
        filters: LibraryViewModel, onReplace: @escaping (String) -> Void
    ) {
        exerciseName = request.exerciseName
        self.savedNames = savedNames
        self.alreadyAdded = alreadyAdded
        self.filters = filters
        self.onReplace = onReplace
        _source = State(initialValue: request.source)
    }

    var body: some View {
        switch source {
        case .similar:
            similar
        case .all:
            AddExerciseView(
                savedNames: savedNames, alreadyAdded: alreadyAdded, filters: filters,
                isReplacing: true, onAdd: onReplace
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
                            onReplace(option.name)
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
                    Text("Instead of \(exerciseName)")
                } footer: {
                    Text("Only shows exercises you have the equipment for.")
                }
                Button("Browse All", systemImage: "magnifyingglass") { source = .all }
            }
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
