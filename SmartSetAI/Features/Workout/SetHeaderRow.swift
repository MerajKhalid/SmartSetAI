import SwiftUI

/// Column widths shared by the heading and the rows, so they line up.
enum SetColumn {
    static let number: CGFloat = 28
    static let done: CGFloat = 44
}

struct SetHeaderRow: View {
    let unit: WeightUnit
    let usesBodyWeight: Bool

    var body: some View {
        HStack(spacing: Theme.Space.s) {
            Text("Set").frame(width: SetColumn.number)
            Text(usesBodyWeight ? "Added \(unit.rawValue)" : unit.rawValue)
                .frame(maxWidth: .infinity)
            Text("Reps").frame(maxWidth: .infinity)
            Text("Done").frame(width: SetColumn.done)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        // The columns can't get wider, so larger words would break apart.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, Theme.Space.s)
        .listRowInsets(.init(top: 0, leading: Theme.Space.s, bottom: 0, trailing: Theme.Space.s))
        .accessibilityHidden(true)
    }
}
