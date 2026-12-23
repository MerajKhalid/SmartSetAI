import SwiftUI

/// Instructions to follow in order, as rows of a list.
struct NumberedSteps: View {
    let steps: [String]

    var body: some View {
        // The steps never change while shown, so their position can identify them.
        ForEach(steps.enumerated(), id: \.offset) { index, step in
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.l) {
                Text("\(index + 1)").font(.figure).foregroundStyle(.accent)
                Text(step)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
