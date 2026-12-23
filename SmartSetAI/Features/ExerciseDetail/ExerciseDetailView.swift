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
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                if !viewModel.stats.isEmpty {
                    ExerciseCharts(viewModel: viewModel, unit: unit)
                    SectionHeader("All sets")
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, Theme.Space.l)
                }
                ForEach(viewModel.days) { DayCard(day: $0, unit: unit) }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.bottom, Theme.Space.xl)
        }
        .background(Backdrop())
        .overlay {
            if viewModel.days.isEmpty {
                ContentUnavailableView(
                    "No sets yet", systemImage: "chart.xyaxis.line",
                    description: Text("Mark a set done to see your progress.")
                )
            }
        }
        .navigationTitle(viewModel.exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
    }
}
