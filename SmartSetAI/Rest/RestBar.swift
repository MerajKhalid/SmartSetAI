import SwiftUI

/// The countdown at the bottom of a workout. A slim bar, until it's tapped or slid up.
struct RestBar: View {
    let timer: RestTimer
    let rest: ClosedRange<Date>
    @State private var size = RestBarSize.small
    @GestureState private var drag = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch size {
            case .large: LargeRestBar(timer: timer, rest: rest) { change(to: .small) }
            case .small: SmallRestBar(rest: rest) { change(to: .large) }
            }
        }
        .transition(.opacity)
        .tint(.accent)
        .foregroundStyle(.white)
        .background(.ink, in: .rect(cornerRadius: Theme.cardRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cardRadius).strokeBorder(.accent.opacity(0.35))
        }
        .clipShape(.rect(cornerRadius: Theme.cardRadius))
        // Dark in light mode too, so a running rest can't be missed.
        .environment(\.colorScheme, .dark)
        .offset(y: offset)
        // Before the buttons, so that sliding from one of them doesn't press it.
        .highPriorityGesture(slide)
        .animation(reduceMotion ? nil : .snappy, value: drag == 0)
        // Each rest begins small. The start stays the same when only the length is changed.
        .onChange(of: rest.lowerBound) { change(to: .small) }
        .padding(.horizontal, Theme.Space.l)
        .padding(.bottom, Theme.Space.s)
        // Any larger, and it would hide the sets.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var slide: some Gesture {
        // Measured on the screen, as the bar itself moves along.
        DragGesture(minimumDistance: 10, coordinateSpace: .global)
            .updating($drag) { value, drag, _ in drag = value.translation.height }
            .onEnded { change(to: size.after(drag: $0.predictedEndTranslation.height)) }
    }

    /// Follows the finger toward the other size, and barely moves the other way.
    private var offset: Double {
        let isUseful = size == .large ? drag > 0 : drag < 0
        return isUseful ? min(max(drag, -Theme.Space.xl), 120) : drag / 10
    }

    private func change(to new: RestBarSize) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .snappy) { size = new }
    }
}
