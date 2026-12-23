import SwiftUI

/// Which set is next, and the weight and reps to do.
struct NextSetDetails: View {
    let set: NextSet
    let unit: WeightUnit

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(set.exerciseName).heroTitleStyle()
                Text("Set \(set.number) of \(set.setCount)")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            if set.reps > 0 {
                // Side by side, unless the text is too large for that.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xl) { numbers }
                    VStack(alignment: .leading) { numbers }
                }
            }
            SetProgress(number: set.number, count: set.setCount)
        }
    }

    @ViewBuilder
    private var numbers: some View {
        // Body weight exercises have no weight to show.
        if set.weightKg > 0 {
            StatBlock(
                value: unit.number(kg: set.weightKg), label: unit.rawValue,
                labelColor: .white.opacity(0.85)
            )
        }
        StatBlock(
            value: set.reps.formatted(), label: set.reps == 1 ? "rep" : "reps",
            labelColor: .white.opacity(0.85)
        )
    }
}
