import SwiftUI

/// Only the countdown, to leave room for the sets.
struct SmallRestBar: View {
    let rest: ClosedRange<Date>
    let onGrow: () -> Void

    var body: some View {
        Button(action: onGrow) {
            HStack(spacing: Theme.Space.l) {
                Text("Rest").font(.headline)
                RestProgress(rest: rest).scaleEffect(y: 1.5)
                Text(timerInterval: rest, countsDown: true)
                    .font(.figure)
                    .foregroundStyle(.accent)
                    .multilineTextAlignment(.trailing)
                    // A timer otherwise takes all the width it can get.
                    .fixedSize()
                    .accessibilityIdentifier("restCountdown")
                Image(systemName: "chevron.up")
                    .font(.footnote.bold())
                    .foregroundStyle(.white.opacity(0.6))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Theme.Space.xl)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows the whole rest timer")
        .accessibilityIdentifier("smallRestBar")
    }
}
