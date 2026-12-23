import SwiftUI

/// A list section's title.
struct SectionHeader: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .font(.title3.bold())
            // Not `.primary`, which a list header turns gray.
            .foregroundStyle(Color.primary)
            .textCase(nil)
    }
}
