import SwiftUI

struct EquipmentSettingsView: View {
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(Equipment.allCases.filter { $0 != .bodyOnly }) { equipment in
                        Toggle(equipment.displayName, isOn: $available[equipment])
                    }
                } footer: {
                    Text("""
                        Turn off what you don't have, and you'll get substitutes for exercises \
                        that need it. "Other equipment" covers things like boxes, sleds and dip \
                        bars. Some body weight exercises, such as pull-ups, still need a bar.
                        """)
                }
            }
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
