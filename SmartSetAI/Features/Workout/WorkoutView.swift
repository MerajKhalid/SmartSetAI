import SwiftUI

struct WorkoutView: View {
    @State private var viewModel: WorkoutViewModel
    @State private var isAddingExercise = false
    @State private var swapping: SwapRequest?
    @State private var replacement: (old: String, new: String)?
    @State private var checkingForm: FormCheckRequest?
    @State private var formResult: (result: FormResult, set: FormCheckRequest.ID)?
    @State private var isConfirmingFinish = false
    @State private var isConfirmingDelete = false
    @FocusState private var isTyping: Bool
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @AppStorage(RepRange.suggestionsKey) private var suggests = true
    @AppStorage(RepRange.storageKey) private var savedRange = RepRange.standard
    @Environment(\.dismiss) private var dismiss
    @Environment(RecoveryStore.self) private var recovery
    @Environment(RestTimer.self) private var restTimer
    @Environment(WatchSync.self) private var watch: WatchSync?

    private var repRange: RepRange? { suggests ? savedRange : nil }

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
            if viewModel.isActive, let advice = recovery.status.score?.advice {
                Section { RecoveryAdviceLabel(advice: advice) }
            }
            ForEach(viewModel.entries) { entrySection($0) }
            Section {
                Button("Add Exercise", systemImage: "plus") {
                    viewModel.exerciseFilters.startNextSearch()
                    isAddingExercise = true
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Hidden while typing, where the keyboard leaves little room.
            if viewModel.isActive, !isTyping, let rest = restTimer.rest {
                RestBar(timer: restTimer, rest: rest)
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
        .sheet(item: $swapping, onDismiss: swapExercise) { request in
            SwapExerciseView(
                request: request, savedNames: viewModel.exerciseNames,
                alreadyAdded: viewModel.entries.map(\.exercise.name),
                filters: viewModel.exerciseFilters
            ) {
                replacement = (request.exerciseName, $0)
            }
        }
        .fullScreenCover(item: $checkingForm, onDismiss: useFormResult) { request in
            FormCheckView(request: request) { formResult = ($0, request.id) }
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
        .onAppear { viewModel.load(unit: unit, repRange: repRange) }
        .onChange(of: unit) { viewModel.load(unit: unit, repRange: repRange) }
        .onChange(of: repRange) { viewModel.load(unit: unit, repRange: repRange) }
        .onChange(of: watch?.changeCount) { viewModel.reloadKeepingEdits() }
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
            if let recommendation = entry.recommendation {
                suggestionRow(recommendation, for: entry)
            }
            if let missing = viewModel.missingEquipment(for: entry, available: available) {
                NeedsEquipmentLabel(equipment: missing)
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
            if let request = viewModel.formCheck(for: entry) {
                Button("Check Form", systemImage: "figure.strengthtraining.traditional") {
                    isTyping = false
                    checkingForm = request
                }
                .accessibilityLabel("Check Form, \(entry.exercise.name)")
            }
            HStack {
                Button("Add Set", systemImage: "plus") { viewModel.addSet(toEntry: entry.id) }
                    .accessibilityLabel("Add Set, \(entry.exercise.name)")
                Spacer()
                if viewModel.isActive {
                    SwapMenu(
                        exerciseName: entry.exercise.name,
                        blockedReason: viewModel.isStarted(entry)
                            ? "You've done a set of this. Unmark it to swap the exercise." : nil,
                        onChoose: chooseSwap
                    )
                }
            }
            // Without this, tapping anywhere in the row would press both buttons.
            .buttonStyle(.borderless)
        }
        .listRowSeparator(.hidden)
    }

    private func suggestionRow(
        _ recommendation: Recommendation, for entry: WorkoutEntry
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                if let title = recommendation.title(unit: viewModel.unit) {
                    Text(title).font(.subheadline.bold())
                }
                Text(recommendation.reasonText(unit: viewModel.unit))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if viewModel.canUseRecommendation(for: entry) {
                Button("Use") {
                    isTyping = false
                    viewModel.useRecommendation(forEntry: entry.id)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Use suggestion, \(entry.exercise.name)")
            }
        }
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

    /// Also waits for the screen to close, for the same reason.
    private func useFormResult() {
        guard let formResult else { return }
        viewModel.useFormResult(formResult.result, forSet: formResult.set)
        self.formResult = nil
    }

    private func finish() {
        if viewModel.finish() { dismiss() }
    }

    private func lastTimeText(_ sets: [SetRow]) -> String {
        sets.map { "\(viewModel.unit.format(kg: $0.weightKg)) × \($0.reps)" }
            .joined(separator: ", ")
    }
}
