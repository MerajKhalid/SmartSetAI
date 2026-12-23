import SwiftUI

@main
struct SmartSetAIWatchApp: App {
    @State private var model: WatchWorkoutModel

    init() {
        let connection = ApplePhoneConnection()
        let model = WatchWorkoutModel(connection: connection, recorder: HealthWorkoutRecorder())
        _model = State(initialValue: model)
        connection.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchWorkoutView(model: model)
                .sensoryFeedback(.success, trigger: model.restsFinished)
        }
    }
}
