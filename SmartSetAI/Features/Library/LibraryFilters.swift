import SwiftUI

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
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text("Only my equipment")
                    Text(available.hidesText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            // Green is only for what's done.
            .tint(.accent)
            .accessibilityLabel("Only my equipment")
            .accessibilityHint(available.hidesText)
            Button("Edit My Equipment") { isEditingEquipment = true }
                .sheet(isPresented: $isEditingEquipment) { EquipmentSettingsView() }
        }
    }
}
