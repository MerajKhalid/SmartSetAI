import SwiftUI

struct TodayHeader: View {
    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            Text("Today")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(.now, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.headline)
                .foregroundStyle(Color.primary.opacity(0.75))
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.s)
    }
}
