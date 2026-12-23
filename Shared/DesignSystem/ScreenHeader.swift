import SwiftUI

/// The large, centered title at the top of a main screen.
struct ScreenHeader: View {
    let title: LocalizedStringKey
    var subtitle: String?

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            Text(title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.headline)
                    .foregroundStyle(Color.primary.opacity(0.75))
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.s)
    }
}
