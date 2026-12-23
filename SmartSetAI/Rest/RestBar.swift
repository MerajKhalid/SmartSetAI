import SwiftUI

/// The countdown at the bottom of a workout.
struct RestBar: View {
    let timer: RestTimer
    let rest: ClosedRange<Date>

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            HStack(alignment: .firstTextBaseline) {
                Text("Rest").font(.title3.bold())
                Spacer()
                Text(timerInterval: rest, countsDown: true)
                    .font(.hero)
                    .foregroundStyle(.accent)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier("restCountdown")
            }
            ProgressView(timerInterval: rest, countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .scaleEffect(y: 2)
            .accessibilityHidden(true)
            HStack(spacing: Theme.Space.s) {
                Button { timer.add(seconds: -RestSettings.step) } label: {
                    label("−\(RestSettings.step)s")
                }
                .accessibilityLabel("Shorten rest by \(RestSettings.step) seconds")
                Button { timer.add(seconds: RestSettings.step) } label: {
                    label("+\(RestSettings.step)s")
                }
                .accessibilityLabel("Lengthen rest by \(RestSettings.step) seconds")
                Button { timer.stop() } label: { label("Skip") }
                    .accessibilityLabel("Skip rest")
            }
            .buttonStyle(.bordered)
        }
        .tint(.accent)
        .padding(Theme.Space.l)
        .background(.bar)
        // Any larger, and it would hide the sets.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.headline).frame(maxWidth: .infinity, minHeight: 30)
    }
}
