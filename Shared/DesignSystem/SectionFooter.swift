import SwiftUI

/// Small print below a list section. Darker than the system's gray, which is too faint on the
/// backdrop.
struct SectionFooter: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Color.primary.opacity(0.75))
    }
}
