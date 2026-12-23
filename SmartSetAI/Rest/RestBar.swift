import SwiftUI

/// The countdown at the bottom of a workout.
struct RestBar: View {
    let timer: RestTimer
    let rest: ClosedRange<Date>

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading) {
                Text("Rest").font(.caption).foregroundStyle(.secondary)
                Text(timerInterval: rest, countsDown: true)
                    .font(.title2.bold())
                    .monospacedDigit()
                    .accessibilityIdentifier("restCountdown")
            }
            Spacer()
            Button("−\(RestSettings.step)s") { timer.add(seconds: -RestSettings.step) }
                .accessibilityLabel("Shorten rest by \(RestSettings.step) seconds")
            Button("+\(RestSettings.step)s") { timer.add(seconds: RestSettings.step) }
                .accessibilityLabel("Lengthen rest by \(RestSettings.step) seconds")
            Button("Skip") { timer.stop() }
                .accessibilityLabel("Skip rest")
        }
        .buttonStyle(.bordered)
        .padding()
        .background(.bar)
    }
}
