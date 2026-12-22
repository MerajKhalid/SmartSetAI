import SwiftUI

struct SessionDetailView: View {
    @State private var viewModel: SessionDetailViewModel
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()

    init(repository: any WorkoutRepository, date: Date) {
        _viewModel = State(
            initialValue: SessionDetailViewModel(repository: repository, date: date)
        )
    }

    var body: some View {
        List(viewModel.groups) { group in
            ExerciseGroupSection(group: group, unit: unit)
        }
        .navigationTitle(viewModel.date.formatted(date: .abbreviated, time: .omitted))
        .errorAlert($viewModel.errorMessage)
        .onAppear { viewModel.load() }
    }
}
