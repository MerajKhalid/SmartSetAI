import SwiftData
import SwiftUI

@main
struct SmartSetAIApp: App {
    private let repository: Result<SwiftDataWorkoutRepository, Error>
    @State private var recovery: RecoveryStore

    init() {
        // UI tests use temporary storage so they never touch real workouts.
        let inMemory = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        if inMemory {
            for key in [
                AvailableEquipment.storageKey, RepRange.storageKey, RepRange.suggestionsKey,
                RecoveryStore.connectedKey,
            ] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
        _recovery = State(initialValue: RecoveryStore(reader: HealthReaderFactory.make()))
        repository = Result {
            SwiftDataWorkoutRepository(
                container: try SwiftDataWorkoutRepository.makeContainer(inMemory: inMemory)
            )
        }
    }

    var body: some Scene {
        WindowGroup {
            switch repository {
            case .success(let repository):
                ContentView(repository: repository, recovery: recovery)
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
