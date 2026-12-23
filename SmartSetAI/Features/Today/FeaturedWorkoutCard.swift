import SwiftUI

/// The first saved workout, as the main card while nothing is in progress.
struct FeaturedWorkoutCard: View {
    let workout: SavedWorkoutSummary
    let onOpen: () -> Void

    private var setCount: Int { workout.exercises.reduce(0) { $0 + $1.setCount } }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(workout.name).font(.heroTitle)
                    Text(workout.exercises.map(\.name).formatted(.list(type: .and)))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(2)
                }
                HStack(alignment: .lastTextBaseline) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Theme.Space.xl) { numbers }
                        VStack(alignment: .leading) { numbers }
                    }
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.headline)
                        .foregroundStyle(.heroDeep)
                        .padding(Theme.Space.l)
                        .background(.white, in: .circle)
                        .accessibilityHidden(true)
                }
            }
            .multilineTextAlignment(.leading)
            .heroCard()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("savedWorkout")
    }

    @ViewBuilder
    private var numbers: some View {
        StatBlock(
            value: workout.exercises.count.formatted(),
            label: workout.exercises.count == 1 ? "exercise" : "exercises",
            font: .figure, labelColor: .white.opacity(0.85)
        )
        StatBlock(
            value: setCount.formatted(), label: setCount == 1 ? "set" : "sets",
            font: .figure, labelColor: .white.opacity(0.85)
        )
    }
}
