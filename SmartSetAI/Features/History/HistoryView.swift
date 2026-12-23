import SwiftUI

struct HistoryView: View {
    @State private var viewModel: HistoryViewModel
    @State private var path = NavigationPath()
    @Namespace private var zoom
    private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
        _viewModel = State(initialValue: HistoryViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                    ScreenHeader(title: "History")
                    if !viewModel.workouts.isEmpty {
                        YearPicker(years: viewModel.years, year: $viewModel.year)
                        ForEach(viewModel.months) { month in
                            MonthCard(month: month, weekdays: viewModel.weekdays, zoom: zoom) {
                                path.append(WorkoutLink(id: $0.id))
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.xl)
            }
            .background(Backdrop())
            .overlay {
                if viewModel.workouts.isEmpty {
                    ContentUnavailableView(
                        "No workouts yet",
                        systemImage: "calendar",
                        description: Text("Workouts you finish will appear here.")
                    )
                }
            }
            .hidesBarTitle("History")
            .workoutDestinations(repository: repository, zoom: zoom)
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
        }
    }
}
