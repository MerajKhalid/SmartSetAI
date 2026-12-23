import SwiftUI

struct ContentView: View {
    let repository: any WorkoutRepository
    let recovery: RecoveryStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            Tab("Today", systemImage: "dumbbell") {
                TodayView(repository: repository)
            }
            Tab("Coach", systemImage: "bubble.left.and.text.bubble.right") {
                CoachView(repository: repository, recovery: recovery)
            }
            Tab("History", systemImage: "calendar") {
                HistoryView(repository: repository)
            }
            Tab("Library", systemImage: "books.vertical") {
                LibraryView()
            }
        }
        .environment(recovery)
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await recovery.refresh() } }
        }
    }
}
