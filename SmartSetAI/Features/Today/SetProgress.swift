import SwiftUI

/// One bar per set of an exercise: earlier sets are filled, and the next one is half lit.
struct SetProgress: View {
    let number: Int
    let count: Int

    var body: some View {
        HStack(spacing: Theme.Space.xs) {
            ForEach(1...max(count, 1), id: \.self) { index in
                Capsule().fill(.white.opacity(opacity(of: index)))
            }
        }
        .frame(height: 5)
        // "Set 1 of 2" already says this.
        .accessibilityHidden(true)
    }

    private func opacity(of index: Int) -> Double {
        if index < number { return 1 }
        return index == number ? 0.5 : 0.18
    }
}
