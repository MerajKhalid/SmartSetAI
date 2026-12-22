import SwiftUI

struct LibraryView: View {
    @State private var viewModel = LibraryViewModel()
    @State private var isEditingEquipment = false
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        let results = viewModel.results(available: available)
        NavigationStack {
            List {
                LibraryFilters(viewModel: viewModel)
                Section("^[\(results.count) exercise](inflect: true)") {
                    ForEach(results) { exercise in
                        NavigationLink(value: exercise) {
                            LibraryExerciseRow(exercise: exercise, available: available)
                        }
                    }
                }
                HiddenResultsSection(
                    exercises: viewModel.hiddenResults(available: available), available: available,
                    alternatives: { viewModel.alternatives(to: $0, available: available) }
                ) { alternative in
                    NavigationLink(value: alternative) {
                        LibraryExerciseRow(exercise: alternative, available: available)
                    }
                } original: { exercise in
                    NavigationLink("View \(exercise.name)", value: exercise)
                }
            }
            .navigationTitle("Library")
            .navigationDestination(for: LibraryExercise.self) {
                LibraryExerciseView(exercise: $0, library: viewModel.library)
            }
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("My Equipment", systemImage: "slider.horizontal.3") {
                        isEditingEquipment = true
                    }
                }
            }
            .sheet(isPresented: $isEditingEquipment) { EquipmentSettingsView() }
        }
    }
}

struct LibraryFilters: View {
    @Bindable var viewModel: LibraryViewModel

    var body: some View {
        Section {
            Picker("Muscle", selection: $viewModel.muscle) {
                Text("Any").tag(Muscle?.none)
                ForEach(Muscle.allCases) { Text($0.displayName).tag(Optional($0)) }
            }
            NavigationLink {
                Form {
                    EquipmentChecklist(
                        options: Equipment.allCases, selection: $viewModel.equipment,
                        footer: "Shows exercises that use any of the ones you check. "
                            + "Check none to see everything."
                    )
                }
                .navigationTitle("Equipment")
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                LabeledContent("Equipment", value: viewModel.equipmentText)
            }
            Toggle("Only what I can do", isOn: $viewModel.onlyAvailable)
        }
    }
}

struct LibraryExerciseRow: View {
    let exercise: LibraryExercise
    let available: AvailableEquipment

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(exercise.name)
            Text(exercise.musclesText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !available[exercise.equipment] {
                NeedsEquipmentLabel(equipment: exercise.equipment)
            }
        }
    }
}

struct NeedsEquipmentLabel: View {
    let equipment: Equipment

    var body: some View {
        Label(equipment.needsText, systemImage: "exclamationmark.triangle")
            .font(.subheadline)
            .foregroundStyle(.orange)
    }
}
