import SwiftUI

/// A large number with a small label after it, such as "135 lb".
struct StatBlock: View {
    let value: String
    let label: String
    var font = Font.hero
    var labelColor = Color.secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
            Text(value).font(font).contentTransition(.numericText())
            Text(label).font(.headline).foregroundStyle(labelColor)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .combine)
    }
}
