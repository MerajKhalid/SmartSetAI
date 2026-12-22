import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var path = NavigationPath()
    @State private var isStarting = false
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @Environment(\.scenePhase) private var scenePhase
    private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
        _viewModel = State(initialValue: TodayViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let active = viewModel.active {
                    Section("In progress") {
                        NavigationLink(value: WorkoutLink(id: active.id)) {
                            HStack {
                                Text(active.name).font(.headline)
                                Spacer()
                                WorkoutTimer(startedAt: active.startedAt)
                            }
                        }
                        .accessibilityIdentifier("activeWorkout")
                    }
                } else {
                    Section {
                        Button("New Workout", systemImage: "plus") { isStarting = true }
                            .font(.headline)
                    }
                }
                if !viewModel.finished.isEmpty {
                    Section("Finished today") {
                        ForEach(viewModel.finished) { workout in
                            NavigationLink(value: WorkoutLink(id: workout.id)) {
                                WorkoutSummaryRow(summary: workout, showsDate: false)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Today")
            .workoutDestinations(repository: repository)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Weight unit", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
            }
            .sheet(isPresented: $isStarting) {
                NewWorkoutView(savedNames: viewModel.savedNames) { name in
                    if let link = viewModel.startWorkout(named: name) { path.append(link) }
                }
            }
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
            // The app may have been left open overnight, so "today" can change.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.load() }
            }
        }
    }
}
