import SwiftUI

/// Has no button on purpose: whether to go lighter is up to the user.
struct RecoveryAdviceLabel: View {
    let advice: String

    var body: some View {
        Label {
            Text(advice)
        } icon: {
            Image(systemName: "bed.double").foregroundStyle(.accent)
        }
        .labelStyle(SideBySideLabelStyle(alignment: .firstTextBaseline))
        .font(.subheadline)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("recoveryAdvice")
    }
}
