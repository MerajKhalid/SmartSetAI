import SwiftData
import SwiftUI

@main
struct SmartSetAIApp: App {
    private let repository: Result<SwiftDataWorkoutRepository, Error>
    /// Nil only when the workouts couldn't be opened.
    private let publisher: WorkoutPublisher?
    @State private var recovery: RecoveryStore
    @State private var rest: RestTimer
    /// Nil in UI tests, and when the workouts couldn't be opened.
    @State private var watch: WatchSync?
    /// Kept here rather than in the window, so it shows once each time the app starts.
    @State private var showsSplash = SplashView.isWanted(arguments: ProcessInfo.processInfo.arguments)

    init() {
        // UI tests use temporary storage so they never touch real workouts.
        let inMemory = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        if inMemory {
            for key in [
                AvailableEquipment.storageKey, RepRange.storageKey, RepRange.suggestionsKey,
                RecoveryStore.connectedKey, RestTimer.endKey, RestSettings.isOnKey,
                RestSettings.secondsKey, RestBarSize.storageKey,
            ] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        _recovery = State(initialValue: RecoveryStore(reader: HealthReaderFactory.make()))
        let rest = RestTimer(notifier: inMemory ? SilentRestNotifier() : LocalRestNotifier())
        _rest = State(initialValue: rest)
        repository = Result {
            SwiftDataWorkoutRepository(
                container: try SwiftDataWorkoutRepository.makeContainer(inMemory: inMemory)
            )
        }
        let opened = try? repository.get()
        #if DEBUG
        // Only ever added to a UI test's temporary storage.
        if inMemory, ProcessInfo.processInfo.arguments.contains(SampleHistory.launchArgument), let opened {
            try? SampleHistory.add(to: opened)
        }
        #endif
        let connection = AppleWatchConnection()
        let watch = inMemory ? nil : opened.map {
            WatchSync(repository: $0, rest: rest, connection: connection)
        }
        _watch = State(initialValue: watch)
        publisher = opened.map { repository in
            let publisher = WorkoutPublisher(
                repository: repository, rest: rest,
                activity: inMemory ? nil : WorkoutActivityController(presenter: LockScreenPresenter()),
                widget: WidgetUpdater(url: inMemory ? nil : WidgetContent.sharedURL), watch: watch
            )
            // Weak, because the publisher already holds on to both of these.
            repository.onChange = { [weak publisher] in publisher?.workoutChanged($0) }
            rest.onChange = { [weak publisher] in publisher?.publish() }
            RestControls.handle = { [weak publisher] in await publisher?.handle($0) }
            return publisher
        }
        // Last, so that a set already waiting is passed on to everything above.
        if watch != nil { connection.activate() }
    }

    var body: some Scene {
        WindowGroup {
            content
                // VoiceOver shouldn't read what the splash screen covers.
                .accessibilityHidden(showsSplash)
                .overlay {
                    if showsSplash {
                        SplashView { showsSplash = false }
                            .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: 0.35), value: showsSplash)
                // Its black text can't be read on the dark splash screen.
                .statusBarHidden(showsSplash)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch repository {
        case .success(let repository):
            ContentView(repository: repository, recovery: recovery, rest: rest, watch: watch) {
                publisher?.publish()
            } linkOpened: {
                // From the widget or the Lock Screen, straight to the workout.
                showsSplash = false
            }
        case .failure(let error):
            ContentUnavailableView(
                "Couldn't open your workouts",
                systemImage: "exclamationmark.triangle",
                description: Text(error.localizedDescription)
            )
        }
    }
}
