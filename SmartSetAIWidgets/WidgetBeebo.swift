import SwiftUI
import WidgetKit

/// Beebo lifting. On a Home Screen with tinted or clear icons, iOS keeps only shapes and not their
/// colors, so his face is shown as a simple symbol there.
struct WidgetBeebo: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Group {
            if renderingMode == .fullColor {
                BeeboFigure(pose: .lifting)
            } else {
                Image(.beebo).resizable().scaledToFit().widgetAccentable()
            }
        }
        .accessibilityHidden(true)
    }
}
