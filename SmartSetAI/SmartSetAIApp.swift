import SwiftData
import SwiftUI

@main
struct SmartSetAIApp: App {
    private let repository: Result<SwiftDataWorkoutRepository, Error>
    @State private var recovery: RecoveryStore
    @State private var rest: RestTimer

    init() {
        // UI tests use temporary storage so they never touch real workouts.
        let inMemory = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        if inMemory {
            for key in [
                AvailableEquipment.storageKey, RepRange.storageKey, RepRange.suggestionsKey,
                RecoveryStore.connectedKey, RestTimer.endKey, RestSettings.isOnKey,
                RestSettings.secondsKey,
            ] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        _recovery = State(initialValue: RecoveryStore(reader: HealthReaderFactory.make()))
        let rest = RestTimer(notifier: inMemory ? SilentRestNotifier() : LocalRestNotifier())
        _rest = State(initialValue: rest)
        repository = Result {
            let repository = SwiftDataWorkoutRepository(
                container: try SwiftDataWorkoutRepository.makeContainer(inMemory: inMemory)
            )
            repository.onChange = { [unowned repository] change in
                let active = try? repository.activeWorkout()
                rest.workoutChanged(change, hasActiveWorkout: active != nil)
            }
            return repository
        }
    }

    var body: some Scene {
        WindowGroup {
            switch repository {
            case .success(let repository):
                ContentView(repository: repository, recovery: recovery, rest: rest)
            case .failure(let error):
                ContentUnavailableView(
                    "Couldn't open your workouts",
                    systemImage: "exclamationmark.triangle",
                    description: Text(error.localizedDescription)
                )
            }
        }
    }
}
