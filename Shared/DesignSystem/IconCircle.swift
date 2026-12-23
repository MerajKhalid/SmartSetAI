import SwiftUI

/// The symbol that gives a card its own identity.
struct IconCircle: View {
    let systemImage: String
    @ScaledMetric(relativeTo: .title3) private var size = 48.0

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.onAccent)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            // Kept from crowding out the text it stands next to.
            .frame(width: min(size, 64), height: min(size, 64))
            .background(.accent, in: .circle)
            .accessibilityHidden(true)
    }
}
