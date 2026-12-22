import SwiftUI

struct ContentView: View {
    let repository: any WorkoutRepository

    var body: some View {
        TodayView(repository: repository)
    }
}
