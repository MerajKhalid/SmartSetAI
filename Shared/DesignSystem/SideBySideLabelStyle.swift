import SwiftUI

/// A symbol next to its title. A list's own label style would wrap large text below the symbol.
struct SideBySideLabelStyle: LabelStyle {
    var alignment = VerticalAlignment.center

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: alignment, spacing: Theme.Space.s) {
            configuration.icon
            configuration.title
        }
    }
}
