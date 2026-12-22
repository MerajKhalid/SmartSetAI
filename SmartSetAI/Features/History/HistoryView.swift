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
            List(viewModel.sessions) { session in
                NavigationLink(value: session.date) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.date, format: .dateTime.weekday(.wide).month().day().year())
                            .font(.headline)
                        Text(session.exerciseNames.formatted(.list(type: .and)))
                        Text("^[\(session.setCount) set](inflect: true)")
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                }
                .accessibilityIdentifier("sessionRow")
            }
            .overlay {
                if viewModel.sessions.isEmpty {
                    ContentUnavailableView(
                        "No workouts yet",
                        systemImage: "calendar",
                        description: Text("Workouts you log will appear here.")
                    )
                }
            }
            .navigationTitle("History")
            .navigationDestination(for: Date.self) { date in
                SessionDetailView(repository: repository, date: date)
            }
            .navigationDestination(for: ExerciseLink.self) { link in
                ExerciseDetailView(repository: repository, exercise: link)
            }
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
        }
    }
}
