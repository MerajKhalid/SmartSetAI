import SwiftData
import SwiftUI

@main
struct SmartSetAIApp: App {
    private let repository: Result<SwiftDataWorkoutRepository, Error>

    init() {
        // UI tests use temporary storage so they never touch real workouts.
        let inMemory = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        if inMemory {
            for key in [
                AvailableEquipment.storageKey, RepRange.storageKey, RepRange.suggestionsKey,
            ] {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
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
                ContentView(repository: repository)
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
