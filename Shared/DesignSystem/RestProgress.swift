import SwiftUI

/// Shrinks as the rest goes by. iOS moves it, so the app doesn't have to be running.
struct RestProgress: View {
    let rest: ClosedRange<Date>

    var body: some View {
        ProgressView(timerInterval: rest, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .tint(.accent)
        .accessibilityHidden(true)
    }
}
