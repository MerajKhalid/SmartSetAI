import SwiftUI

/// The symbol that gives a card its own identity.
struct IconCircle: View {
    let systemImage: String
    @ScaledMetric(relativeTo: .title3) private var size = 48.0

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.onAccent)
            .frame(width: size, height: size)
            .background(.accent, in: .circle)
            .accessibilityHidden(true)
    }
}
