import SwiftUI

struct HistoryView: View {
    @State private var viewModel: HistoryViewModel
    @Namespace private var zoom
    private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
        _viewModel = State(initialValue: HistoryViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                    ScreenHeader(title: "History")
                    if !viewModel.workouts.isEmpty { WeeksCard(weeks: viewModel.weeks) }
                    ForEach(viewModel.months) { month in
                        SectionHeader("\(month.start, format: .dateTime.month(.wide).year())")
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, Theme.Space.l)
                        ForEach(month.workouts) { workout in
                            NavigationLink(value: WorkoutLink(id: workout.id)) {
                                WorkoutSummaryRow(summary: workout, showsDate: true).card()
                            }
                            .buttonStyle(.card)
                            .accessibilityIdentifier("workoutRow")
                            .zoomSource(id: workout.id, in: zoom)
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
