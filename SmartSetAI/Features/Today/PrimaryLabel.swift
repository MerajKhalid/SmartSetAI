import SwiftUI

/// Looks like the main button, for a card that is already a button as a whole.
struct PrimaryLabel: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .labelStyle(SideBySideLabelStyle())
            .multilineTextAlignment(.center)
            .font(.headline)
            .foregroundStyle(.heroDeep)
            .padding(.vertical, Theme.Space.l)
            .padding(.horizontal, Theme.Space.l)
            .frame(maxWidth: .infinity, minHeight: Theme.mainButtonHeight)
            .background(.white, in: .capsule)
    }
}
