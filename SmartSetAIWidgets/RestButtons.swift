import AppIntents
import SwiftUI

struct RestButtons: View {
    var body: some View {
        HStack(spacing: Theme.Space.s) {
            Button(intent: LengthenRestIntent()) { label("+\(LengthenRestIntent.seconds)s") }
                .accessibilityLabel("Lengthen rest by \(LengthenRestIntent.seconds) seconds")
            Button(intent: SkipRestIntent()) { label("Skip") }
                .accessibilityLabel("Skip rest")
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .tint(.accent)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 30)
    }
}
