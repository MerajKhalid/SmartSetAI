import SwiftUI

/// The time left to rest, as the only thing on the screen.
struct WatchRestView: View {
    let rest: ClosedRange<Date>
    /// Only leaves this view. The rest goes on, because it belongs to the iPhone.
    let onNextSet: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            Text(timerInterval: rest, countsDown: true)
                .font(.hero)
                .foregroundStyle(.accent)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityLabel("Rest")
            ProgressView(timerInterval: rest, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(.accent)
            .accessibilityHidden(true)
            Button("Next Set", action: onNextSet).buttonStyle(.secondary)
        }
    }
}
