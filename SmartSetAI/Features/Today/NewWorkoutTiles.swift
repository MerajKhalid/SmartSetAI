import SwiftUI

/// The ways to begin a workout that isn't saved yet.
struct NewWorkoutTiles: View {
    /// False when the main card offers it, or a workout is already in progress.
    let showsQuick: Bool
    let onQuick: () -> Void
    let onCreate: () -> Void
    let onStarter: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Space.m))
            : AnyLayout(HStackLayout(spacing: Theme.Space.m))
        layout {
            if showsQuick {
                Button("Quick Workout", systemImage: "bolt.fill", action: onQuick)
            }
            Button("Create Workout", systemImage: "plus", action: onCreate)
            Button("Starter Workouts", systemImage: "square.stack.fill", action: onStarter)
        }
        .buttonStyle(TileButtonStyle())
        .fixedSize(horizontal: false, vertical: true)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }
}
