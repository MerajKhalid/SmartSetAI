import SwiftUI

struct HistoryView: View {
    @State private var viewModel: HistoryViewModel
    private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
        _viewModel = State(initialValue: HistoryViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            List(viewModel.workouts) { workout in
                NavigationLink(value: WorkoutLink(id: workout.id)) {
                    WorkoutSummaryRow(summary: workout, showsDate: true)
                }
                .accessibilityIdentifier("workoutRow")
            }
            .overlay {
                if viewModel.workouts.isEmpty {
                    ContentUnavailableView(
                        "No workouts yet",
                        systemImage: "calendar",
                        description: Text("Workouts you finish will appear here.")
                    )
                }
            }
            .navigationTitle("History")
            .workoutDestinations(repository: repository)
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
        }
    }
}
