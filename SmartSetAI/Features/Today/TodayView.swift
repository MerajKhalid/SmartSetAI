import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var path = NavigationPath()
    @State private var isCreating = false
    @State private var isShowingSettings = false
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(RecoveryStore.self) private var recovery
    @Environment(WatchSync.self) private var watch: WatchSync?
    private let repository: any WorkoutRepository
    /// Set when the widget or the Lock Screen was tapped, until it has been opened.
    @Binding private var link: AppLink?

    init(repository: any WorkoutRepository, link: Binding<AppLink?>) {
        _link = link
        self.repository = repository
        _viewModel = State(initialValue: TodayViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let active = viewModel.active {
                    Section("In progress") {
                        NavigationLink(value: WorkoutLink(id: active.id)) {
                            HStack {
                                Text(active.name).font(.headline)
                                Spacer()
                                WorkoutTimer(startedAt: active.startedAt)
                            }
                        }
                        .accessibilityIdentifier("activeWorkout")
                    }
                }
                if recovery.isConnected {
                    Section {
                        NavigationLink(value: RecoveryLink()) {
                            LabeledContent("Recovery", value: recovery.status.summary)
                        }
                        .accessibilityIdentifier("recoveryRow")
                    }
                }
                Section {
                    ForEach(viewModel.saved) { workout in
                        NavigationLink(value: SavedWorkoutLink(id: workout.id)) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(workout.name).font(.headline)
                                Text(workout.exercises.map(\.name).formatted(.list(type: .and)))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityIdentifier("savedWorkout")
                    }
                    Button("Create Workout", systemImage: "plus") { isCreating = true }
                    NavigationLink(value: StarterWorkoutsLink()) {
                        Label("Starter Workouts", systemImage: "list.bullet.rectangle")
                    }
                } header: {
                    Text("Saved workouts")
                } footer: {
                    if viewModel.saved.isEmpty {
                        Text("Create a workout once, then start it whenever you like.")
                    }
                }
                if viewModel.active == nil {
                    Section {
                        Button("Quick Workout", systemImage: "bolt") {
                            if let link = viewModel.startQuickWorkout() { path.append(link) }
                        }
                    } footer: {
                        Text("For a one-off session. It's kept in History but can't be reused.")
                    }
                }
                if !viewModel.finished.isEmpty {
                    Section("Finished today") {
                        ForEach(viewModel.finished) { workout in
                            NavigationLink(value: WorkoutLink(id: workout.id)) {
                                WorkoutSummaryRow(summary: workout, showsDate: false)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Today")
            .workoutDestinations(repository: repository)
            .navigationDestination(for: SavedWorkoutLink.self) { link in
                SavedWorkoutView(repository: repository, link: link) { started in
                    // Replaces the saved workout's screen, so finishing returns to Today.
                    path = NavigationPath([started])
                }
            }
            .navigationDestination(for: RecoveryLink.self) { _ in RecoveryView() }
            .navigationDestination(for: StarterWorkoutsLink.self) { _ in StarterWorkoutsView() }
            .navigationDestination(for: StarterWorkout.self) { workout in
                StarterWorkoutView(repository: repository, workout: workout) { started in
                    path = NavigationPath([started])
                } onSaved: {
                    // Back to Today, where the new saved workout is listed.
                    path = NavigationPath()
                    viewModel.load()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") { isShowingSettings = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Weight unit", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
            }
            .sheet(isPresented: $isCreating) {
                SavedWorkoutEditorView(repository: repository) { viewModel.load() }
            }
            .sheet(isPresented: $isShowingSettings) { SettingsView() }
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
            .onChange(of: watch?.changeCount) { viewModel.load() }
            .onChange(of: link, initial: true) { openLink() }
            // The app may have been left open overnight, so "today" can change.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.load() }
            }
        }
    }

    private func openLink() {
        guard let link else { return }
        self.link = nil
        isShowingSettings = false
        path = NavigationPath(viewModel.open(link).map { [$0] } ?? [])
    }
}
