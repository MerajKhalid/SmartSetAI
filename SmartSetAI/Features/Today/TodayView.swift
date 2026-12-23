import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var path = NavigationPath()
    @State private var isCreating = false
    @State private var isShowingSettings = false
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
            cards
            .sensoryFeedback(.success, trigger: viewModel.loggedCount)
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .workoutDestinations(repository: repository, zoom: zoom)
            .navigationDestination(for: SavedWorkoutLink.self) { link in
                SavedWorkoutView(repository: repository, link: link) { started in
                    // Replaces the saved workout's screen, so finishing returns to Today.
                    path = NavigationPath([started])
                }
                .zoomTransition(from: link.id, in: zoom)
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
                // The title is in the content. The bar still needs one, for the back button.
                ToolbarItem(placement: .principal) { Color.clear.accessibilityHidden(true) }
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

    private var cards: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                TodayHeader()
                mainCard
                if !otherSaved.isEmpty {
                    title(featured == nil ? "Saved workouts" : "More saved workouts")
                    ForEach(otherSaved) { workout in
                        SavedWorkoutCard(workout: workout) { open(workout) }
                            .cardMotion(id: workout.id, in: zoom)
                    }
                }
                if recovery.isConnected {
                    RecoveryCard(summary: recovery.status.summary) { path.append(RecoveryLink()) }
                }
                title("New workout")
                NewWorkoutTiles(
                    showsQuick: featured != nil,
                    onQuick: startQuickWorkout,
                    onCreate: { isCreating = true },
                    onStarter: { path.append(StarterWorkoutsLink()) }
                )
                if !viewModel.finished.isEmpty {
                    title("Finished today")
                    ForEach(viewModel.finished) { workout in
                        FinishedWorkoutCard(workout: workout) {
                            path.append(WorkoutLink(id: workout.id))
                        }
                        .cardMotion(id: workout.id, in: zoom)
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.bottom, Theme.Space.xl)
        }
        .background(Backdrop())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if viewModel.active != nil, let rest = restTimer.rest {
                RestBar(timer: restTimer, rest: rest)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: restTimer.rest == nil)
    }

    @ViewBuilder
    private var mainCard: some View {
        if let active = viewModel.active {
            ActiveWorkoutCard(
                workout: active, nextSet: viewModel.nextSet, unit: unit,
                onLog: viewModel.logNextSet
            ) {
                path.append(WorkoutLink(id: active.id))
            }
            .cardMotion(id: active.id, in: zoom)
        } else if let featured {
            FeaturedWorkoutCard(workout: featured) { open(featured) }
                .cardMotion(id: featured.id, in: zoom)
        } else {
            QuickWorkoutCard(onStart: startQuickWorkout)
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        SectionHeader(text)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Theme.Space.m)
    }

    private func open(_ workout: SavedWorkoutSummary) {
        path.append(SavedWorkoutLink(id: workout.id))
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
