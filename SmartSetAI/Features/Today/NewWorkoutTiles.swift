import SwiftUI

/// The ways to begin a workout that isn't saved yet.
struct NewWorkoutTiles: View {
    let onCreate: () -> Void
    let onStarter: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Space.m))
            : AnyLayout(HStackLayout(spacing: Theme.Space.m))
        layout {
            Button("Create Workout", systemImage: "plus", action: onCreate)
            Button("Starter Workouts", systemImage: "square.stack.fill", action: onStarter)
        }
        .labelStyle(TileLabelStyle())
        .buttonStyle(.card)
        .fixedSize(horizontal: false, vertical: true)
    }
}
