import SwiftUI
import WidgetKit

/// Looks like the app's button on a main card. The one main button is white, others are quieter.
struct WidgetButtonLabel: View {
    let text: String
    let isMain: Bool
    @Environment(\.widgetRenderingMode) private var renderingMode

    /// With tinted icons, dark text on white would turn into one plain shape.
    private var isWhite: Bool { isMain && renderingMode == .fullColor }

    var body: some View {
        Text(text)
            .font(.subheadline.bold())
            .foregroundStyle(isWhite ? Color.heroDeep : Color.white)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Theme.Space.s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.white.opacity(isWhite ? 1 : 0.16), in: .capsule)
    }
}
