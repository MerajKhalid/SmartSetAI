import SwiftUI

/// One bar per set, green once it's done. Quicker to read than "1 of 3 sets done".
struct SetBars: View {
    let sets: [WorkoutSnapshot.SetItem]

    var body: some View {
        HStack(spacing: Theme.Space.xs) {
            ForEach(sets) { set in
                Capsule().fill(set.isCompleted ? AnyShapeStyle(.done) : AnyShapeStyle(.quaternary))
            }
        }
        .frame(height: 6)
        .accessibilityElement()
        .accessibilityLabel("\(sets.count(where: \.isCompleted)) of \(sets.count) sets done")
    }
}
