import SwiftUI

struct ExerciseDetailView: View {
    @State private var viewModel: ExerciseDetailViewModel
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()

    init(repository: any WorkoutRepository, exercise: ExerciseLink) {
        _viewModel = State(
            initialValue: ExerciseDetailViewModel(repository: repository, exercise: exercise)
        )
    }

    var body: some View {
        List {
            if !viewModel.stats.isEmpty {
                Section {
                    ProgressChart(
                        title: "Heaviest weight", stats: viewModel.stats,
                        value: \.heaviestKg, unit: unit, style: .line
                    )
                }
                Section {
                    ProgressChart(
                        title: "Total volume", stats: viewModel.stats,
                        value: \.volumeKg, unit: unit, style: .bar, maxDecimals: 0
                    )
                } footer: {
                    Text("Volume is weight × reps, added up for the day.")
                }
            }
            ForEach(viewModel.days) { day in
                Section(day.day.formatted(date: .abbreviated, time: .omitted)) {
                    ForEach(day.rows) { SetRowView(row: $0, unit: unit) }
                }
            }
        }
        .overlay {
            if viewModel.days.isEmpty {
                ContentUnavailableView("No sets yet", systemImage: "chart.xyaxis.line")
            }
        }
        .navigationTitle(viewModel.exercise.name)
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
    }
}
