import SwiftUI

struct NeedsEquipmentLabel: View {
    let equipment: Equipment

    var body: some View {
        // A list would put a wide gap between a label's symbol and its text.
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
            Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
            Text(equipment.needsText)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.warning)
    }
}
