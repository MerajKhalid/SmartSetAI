import SwiftUI

struct EquipmentSettingsView: View {
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                EquipmentChecklist(
                    options: Equipment.ownable, selection: $available.owned,
                    footer: """
                        Check everything you have, and you'll get substitutes for exercises that \
                        need something else. "Other equipment" covers things like boxes, sleds \
                        and dip bars. Some body weight exercises, such as pull-ups, still need a bar.
                        """
                )
                .listRowBackground(Color.surface)
            }
            .onBackdrop()
            .navigationTitle("My Equipment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
