import SwiftUI

/// Large numbers side by side, or below each other when the text is too large for that.
struct FlowingFigures<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xl) { content }
            VStack(alignment: .leading) { content }
        }
    }
}
