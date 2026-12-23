import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var path = NavigationPath()
    @State private var isCreating = false
    @State private var isShowingSettings = false
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(RecoveryStore.self) private var recovery
    @Environment(RestTimer.self) private var restTimer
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
            list
            .sensoryFeedback(.success, trigger: viewModel.loggedCount)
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

    private var list: some View {
        List {
            if let active = viewModel.active {
                ActiveWorkoutSection(
                    workout: active, nextSet: viewModel.nextSet, unit: unit,
                    onLog: viewModel.logNextSet
                ) {
                    path.append(WorkoutLink(id: active.id))
                }
            }
            if let featured {
                Section {
                    FeaturedWorkoutRow(workout: featured) {
                        path.append(SavedWorkoutLink(id: featured.id))
                    }
                }
            } else if viewModel.active == nil {
                Section { QuickWorkoutRow(onStart: startQuickWorkout) }
            }
            if !otherSaved.isEmpty {
                Section {
                    ForEach(otherSaved) { SavedWorkoutRow(workout: $0) }
                        .listRowBackground(Color.surface)
                } header: {
                    SectionHeader(featured == nil ? "Saved workouts" : "More saved workouts")
                }
            }
            if recovery.isConnected {
                Section {
                    NavigationLink(value: RecoveryLink()) {
                        LabeledContent("Recovery", value: recovery.status.summary)
                    }
                    .accessibilityIdentifier("recoveryRow")
                    .listRowBackground(Color.surface)
                }
            }
            Section {
                NewWorkoutTiles(
                    showsQuick: featured != nil,
                    onQuick: startQuickWorkout,
                    onCreate: { isCreating = true },
                    onStarter: { path.append(StarterWorkoutsLink()) }
                )
            } header: {
                SectionHeader("New workout")
            } footer: {
                if viewModel.saved.isEmpty {
                    Text("Create a workout once, then start it whenever you like.")
                } else if viewModel.active == nil {
                    Text("A quick workout is kept in History but can't be reused.")
                }
            }
            if !viewModel.finished.isEmpty {
                Section {
                    ForEach(viewModel.finished) { workout in
                        NavigationLink(value: WorkoutLink(id: workout.id)) {
                            WorkoutSummaryRow(summary: workout, showsDate: false)
                        }
                    }
                    .listRowBackground(Color.surface)
                } header: {
                    SectionHeader("Finished today")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Backdrop())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if viewModel.active != nil, let rest = restTimer.rest {
                RestBar(timer: restTimer, rest: rest)
            }
        }
    }

    /// The main card belongs to the workout in progress, if there is one.
    private var featured: SavedWorkoutSummary? {
        viewModel.active == nil ? viewModel.saved.first : nil
    }

    private var otherSaved: [SavedWorkoutSummary] {
        featured == nil ? viewModel.saved : Array(viewModel.saved.dropFirst())
    }

    private func startQuickWorkout() {
        if let link = viewModel.startQuickWorkout() { path.append(link) }
    }

    private func openLink() {
        guard let link else { return }
        self.link = nil
        isShowingSettings = false
        path = NavigationPath(viewModel.open(link).map { [$0] } ?? [])
    }
}
