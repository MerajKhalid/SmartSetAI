import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var isAddingSet = false
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()
    @Environment(\.scenePhase) private var scenePhase
    private let repository: any WorkoutRepository

    init(repository: any WorkoutRepository) {
        self.repository = repository
        _viewModel = State(initialValue: TodayViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.groups) { group in
                    Section(group.name) {
                        ForEach(group.rows) { row in
                            SetRowView(row: row, unit: unit)
                                .swipeActions {
                                    Button("Delete", role: .destructive) {
                                        viewModel.deleteSet(id: row.id)
                                    }
                                }
                        }
                    }
                }
            }
            .overlay {
                if viewModel.groups.isEmpty {
                    ContentUnavailableView(
                        "No sets yet",
                        systemImage: "dumbbell",
                        description: Text("Tap Add Set to start today's workout.")
                    )
                }
            }
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Picker("Weight unit", selection: $unit) {
                        ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Set", systemImage: "plus") { isAddingSet = true }
                }
            }
            .sheet(isPresented: $isAddingSet) {
                AddSetView(repository: repository, unit: unit) { viewModel.load() }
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
