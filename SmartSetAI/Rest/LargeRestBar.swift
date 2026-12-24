import SwiftUI

struct LargeRestBar: View {
    let timer: RestTimer
    let rest: ClosedRange<Date>
    let onShrink: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            HStack(alignment: .firstTextBaseline) {
                Text("Rest").font(.title3.bold())
                Spacer()
                Text(timerInterval: rest, countsDown: true)
                    .font(.hero)
                    .foregroundStyle(.accent)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier("restCountdown")
            }
            RestProgress(rest: rest).scaleEffect(y: 2.5)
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
        .padding(Theme.Space.xl)
        .overlay(alignment: .top) {
            // Shows that it slides. Can be tapped too, for anyone who can't slide.
            Button(action: onShrink) {
                Capsule()
                    .fill(.white.opacity(0.4))
                    .frame(width: 40, height: 5)
                    .padding(.top, Theme.Space.s)
                    .frame(width: 88, height: Theme.minTapSize, alignment: .top)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Make rest timer smaller")
        }
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.headline).frame(maxWidth: .infinity, minHeight: 30)
    }
}
