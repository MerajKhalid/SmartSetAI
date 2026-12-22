import SwiftUI

struct WorkoutView: View {
    @State private var viewModel: WorkoutViewModel
    @State private var isAddingExercise = false
    @State private var isConfirmingFinish = false
    @State private var isConfirmingDelete = false
    @FocusState private var isTyping: Bool
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss

    init(repository: any WorkoutRepository, workout: WorkoutLink) {
        _viewModel = State(
            initialValue: WorkoutViewModel(repository: repository, workout: workout)
        )
    }

    var body: some View {
        List {
            if let summary = viewModel.summary {
                Section { timeRow(summary) }
            }
            ForEach(viewModel.entries) { entrySection($0) }
            Section {
                Button("Add Exercise", systemImage: "plus") {
                    viewModel.exerciseFilters.startNextSearch()
                    isAddingExercise = true
                }
            }
        }
        .navigationTitle(viewModel.summary?.name ?? "")
        .toolbar { toolbar }
        .sheet(isPresented: $isAddingExercise) {
            AddExerciseView(
                savedNames: viewModel.exerciseNames,
                alreadyAdded: viewModel.entries.map(\.exercise.name),
                filters: viewModel.exerciseFilters
            ) {
                viewModel.addExercise(named: $0)
            }
        }
        .alert("Finish workout?", isPresented: $isConfirmingFinish) {
            Button("Finish") { finish() }
            Button("Keep Going", role: .cancel) {}
        } message: {
            Text("^[\(viewModel.unfinishedSetCount) set](inflect: true) not marked done will be removed.")
        }
        .alert("Delete this workout?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive) { viewModel.deleteWorkout() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its sets will be deleted too. This can't be undone.")
        }
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load(unit: unit) }
        .onChange(of: unit) { viewModel.load(unit: unit) }
        .onChange(of: viewModel.isGone) { _, isGone in
            if isGone { dismiss() }
        }
    }

    @ViewBuilder
    private func timeRow(_ summary: WorkoutSummary) -> some View {
        if viewModel.isActive {
            LabeledContent("Workout time") {
                WorkoutTimer(startedAt: summary.startedAt).font(.title3.bold())
            }
        } else {
            LabeledContent("Date") {
                Text(summary.startedAt, format: .dateTime.month().day().year())
            }
            if let duration = summary.durationText {
                LabeledContent("Workout time", value: duration)
            }
        }
    }

    private func entrySection(_ entry: WorkoutEntry) -> some View {
        Section {
            NavigationLink(value: entry.exercise) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.exercise.name).font(.headline)
                    if !entry.lastTime.isEmpty {
                        Text("Last time: \(lastTimeText(entry.lastTime))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .swipeActions(allowsFullSwipe: false) {
                Button("Remove", role: .destructive) { viewModel.removeEntry(id: entry.id) }
            }
            if let suggestion = viewModel.swapSuggestion(for: entry, available: available) {
                SwapRow(exerciseName: entry.exercise.name, suggestion: suggestion) {
                    viewModel.swapExercise(inEntry: entry.id, with: $0)
                }
            }
            if !entry.sets.isEmpty {
                SetHeaderRow(unit: viewModel.unit)
            }
            ForEach(Array(entry.sets.enumerated()), id: \.element.id) { index, set in
                SetEditorRow(
                    number: index + 1, exerciseName: entry.exercise.name,
                    set: set, viewModel: viewModel, focus: $isTyping
                )
                .swipeActions {
                    Button("Delete", role: .destructive) { viewModel.deleteSet(id: set.id) }
                }
            }
            Button("Add Set", systemImage: "plus") { viewModel.addSet(toEntry: entry.id) }
                .accessibilityLabel("Add Set, \(entry.exercise.name)")
        }
        .listRowSeparator(.hidden)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("Delete Workout", systemImage: "trash", role: .destructive) {
                    isConfirmingDelete = true
                }
            }
        }
        if viewModel.isActive {
            ToolbarItem(placement: .confirmationAction) {
                Button("Finish") {
                    isTyping = false
                    if viewModel.unfinishedSetCount > 0 {
                        isConfirmingFinish = true
                    } else {
                        finish()
                    }
                }
            }
        }
        // Number keyboards have no return key, so they need a way to close.
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Close Keyboard", systemImage: "keyboard.chevron.compact.down") {
                isTyping = false
            }
        }
    }

    private func finish() {
        if viewModel.finish() { dismiss() }
    }

    private func lastTimeText(_ sets: [SetRow]) -> String {
        sets.map { "\(viewModel.unit.format(kg: $0.weightKg)) × \($0.reps)" }
            .joined(separator: ", ")
    }
}
