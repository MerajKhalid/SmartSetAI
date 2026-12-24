import SwiftUI
import WidgetKit

/// One thing to do, with Beebo. Tapping anywhere on the widget does it.
struct WidgetMessage: View {
    let title: String
    let detail: String
    /// Shows the time since then instead of the detail.
    var since: Date?
    /// Only where there's room for a button.
    let action: String
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 0) {
                WidgetBeebo().frame(height: 68)
                Spacer(minLength: Theme.Space.xs)
                words
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            HStack(spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: 0) {
                    words
                    Spacer(minLength: Theme.Space.s)
                    WidgetButtonLabel(text: action, isMain: true).frame(height: 44)
                }
                WidgetBeebo()
            }
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline.width(.expanded))
                .lineLimit(since == nil ? 2 : 1)
                .minimumScaleFactor(0.6)
            if let since {
                Text(timerInterval: since...Date.distantFuture, countsDown: false)
                    .liveFigure(.title2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel("Workout time")
            } else {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}
