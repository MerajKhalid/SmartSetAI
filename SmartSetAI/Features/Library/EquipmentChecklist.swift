import SwiftUI

/// A form section for checking any number of equipment types, or all or none at once.
struct EquipmentChecklist: View {
    let options: [Equipment]
    @Binding var selection: Set<Equipment>
    let footer: String

    var body: some View {
        Section {
            Button("Select All") { selection = Set(options) }
                .disabled(selection == Set(options))
            Button("Deselect All") { selection = [] }
                .disabled(selection.isEmpty)
        }
        Section {
            ForEach(options) { equipment in
                let isSelected = selection.contains(equipment)
                Button {
                    selection.formSymmetricDifference([equipment])
                } label: {
                    HStack {
                        Text(equipment.displayName)
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        } footer: {
            SectionFooter(footer)
        }
    }
}
