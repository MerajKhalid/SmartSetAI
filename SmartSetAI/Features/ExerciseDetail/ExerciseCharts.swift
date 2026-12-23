import SwiftUI

struct ExerciseCharts: View {
    @Bindable var viewModel: ExerciseDetailViewModel
    let unit: WeightUnit

    var body: some View {
        let best = viewModel.best(in: unit)
        let totals = viewModel.totals(in: unit)
        let label = viewModel.usesWeight ? unit.rawValue : "reps"
        // One choice for both charts, so they always show the same time.
        if viewModel.ranges.count > 1 {
            Picker("Time shown", selection: $viewModel.range) {
                ForEach(viewModel.ranges) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        if best.isEmpty {
            Text("No sets in this time.").foregroundStyle(.secondary).card()
        } else {
            BestChart(
                title: viewModel.usesWeight ? "Heaviest weight" : "Most reps in a set",
                points: best, unit: label
            )
            TotalChart(
                title: viewModel.usesWeight ? "Total volume" : "Total reps",
                explanation: viewModel.usesWeight
                    ? "Volume is weight × reps, added up." : "The reps of all sets, added up.",
                bars: totals.bars, period: totals.period, unit: label
            )
        }
    }
}
