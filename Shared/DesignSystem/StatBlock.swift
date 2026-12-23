import SwiftUI

/// A large number with a small label after it, such as "135 lb".
struct StatBlock: View {
    let value: String
    let label: String
    var font = Font.hero

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
            Text(value).font(font)
            Text(label).font(.headline).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .combine)
    }
}
