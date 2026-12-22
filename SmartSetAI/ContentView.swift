import SwiftUI

struct ContentView: View {
    let repository: any WorkoutRepository

    var body: some View {
        TabView {
            Tab("Today", systemImage: "dumbbell") {
                TodayView(repository: repository)
            }
            Tab("History", systemImage: "calendar") {
                HistoryView(repository: repository)
            }
            Tab("Library", systemImage: "books.vertical") {
                LibraryView()
            }
        }
    }
}
