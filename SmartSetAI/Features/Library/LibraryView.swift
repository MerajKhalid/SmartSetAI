import SwiftUI

struct LibraryView: View {
    @State private var viewModel = LibraryViewModel()
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        let results = viewModel.results(available: available)
        let hidden = viewModel.hiddenResults(available: available)
        NavigationStack {
            List {
                LibraryFilters(viewModel: viewModel)
                if !results.isEmpty {
                    Section("^[\(results.count) exercise](inflect: true)") {
                        ForEach(results) { exercise in
                            NavigationLink(value: exercise) {
                                LibraryExerciseRow(exercise: exercise, available: available)
                            }
                        }
                    }
                } else if hidden.isEmpty {
                    Text("No exercises found").foregroundStyle(.secondary)
                }
                HiddenResultsSection(
                    exercises: hidden,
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
        }
    }
}

struct LibraryFilters: View {
    @Bindable var viewModel: LibraryViewModel
    @State private var isEditingEquipment = false
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        Section {
            Picker("Muscle", selection: $viewModel.muscle) {
                Text("Any").tag(Muscle?.none)
                ForEach(Muscle.allCases) { Text($0.displayName).tag(Optional($0)) }
            }
            Toggle(isOn: $viewModel.onlyAvailable) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Only my equipment")
                    Text(available.hidesText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityLabel("Only my equipment")
            .accessibilityHint(available.hidesText)
            Button("Edit My Equipment") { isEditingEquipment = true }
                .sheet(isPresented: $isEditingEquipment) { EquipmentSettingsView() }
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
            .foregroundStyle(.warning)
    }
}
