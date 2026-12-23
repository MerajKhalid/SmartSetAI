import SwiftUI

private enum AppTab { case today, coach, history, library }

struct ContentView: View {
    let repository: any WorkoutRepository
    let recovery: RecoveryStore
    let rest: RestTimer
    let watch: WatchSync?
    /// Brings the widget, the Lock Screen and the watch up to date.
    let publish: () -> Void
    let linkOpened: () -> Void
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @State private var tab = AppTab.today
    @State private var link: AppLink?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $tab) {
            Tab("Today", systemImage: "dumbbell", value: AppTab.today) {
                TodayView(repository: repository, link: $link)
            }
            Tab("Coach", image: "Beebo", value: AppTab.coach) {
                CoachView(repository: repository, recovery: recovery)
            }
            Tab("History", systemImage: "calendar", value: AppTab.history) {
                HistoryView(repository: repository)
            }
            Tab("Library", systemImage: "books.vertical", value: AppTab.library) {
                LibraryView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .environment(recovery)
        .environment(rest)
        .environment(watch)
        .onChange(of: unit) { publish() }
        .sensoryFeedback(.success, trigger: rest.finishedCount)
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            rest.finishIfOver()
            publish()
            Task { await recovery.refresh() }
        }
        .onOpenURL { url in
            guard let opened = AppLink(url: url) else { return }
            tab = .today
            link = opened
            linkOpened()
        }
    }
}
