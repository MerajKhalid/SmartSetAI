import SwiftUI

/// Has no button on purpose: whether to go lighter is up to the user.
struct RecoveryAdviceLabel: View {
    let advice: String

    var body: some View {
        Label(advice, systemImage: "bed.double")
            .font(.subheadline)
            .accessibilityIdentifier("recoveryAdvice")
    }
}
