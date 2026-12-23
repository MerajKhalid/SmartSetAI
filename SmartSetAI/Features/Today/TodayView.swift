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
            .screenTitle("Today", symbol: Image(systemName: "dumbbell.fill"))
            .workoutDestinations(repository: repository, zoom: zoom)
            .navigationDestination(for: SavedWorkoutsLink.self) { _ in
                SavedWorkoutsView(workouts: viewModel.saved, zoom: zoom) { workout in
                    path.append(SavedWorkoutLink(id: workout.id))
                } onCreate: {
                    isCreating = true
                }
                .onAppear(perform: viewModel.load)
            }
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
                    // To the folder, where the new saved workout is listed.
                    path = NavigationPath([SavedWorkoutsLink()])
                    viewModel.load()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    WeightUnitButton(unit: $unit)
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") { isShowingSettings = true }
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
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                Text(viewModel.today, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.headline)
                    .foregroundStyle(Color.primary.opacity(0.75))
                mainCard
                SavedWorkoutsFolderCard(count: viewModel.saved.count) {
                    path.append(SavedWorkoutsLink())
                }
                if recovery.isConnected {
                    RecoveryCard(summary: recovery.status.summary) { path.append(RecoveryLink()) }
                }
                title("New workout")
                NewWorkoutTiles(
                    onCreate: { isCreating = true },
                    onStarter: { path.append(StarterWorkoutsLink()) }
                )
                if !viewModel.finished.isEmpty {
                    title("Finished today")
                    ForEach(viewModel.finished) { workout in
                        FinishedWorkoutCard(workout: workout) {
                            path.append(WorkoutLink(id: workout.id))
                        }
                        .zoomSource(id: workout.id, in: zoom)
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
            ActiveWorkoutCard(workout: active, nextSet: viewModel.nextSet, unit: unit) {
                path.append(WorkoutLink(id: active.id))
            }
            .zoomSource(id: active.id, in: zoom)
        } else {
            QuickWorkoutCard(onStart: startQuickWorkout)
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        SectionHeader(text)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, Theme.Space.l)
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
