import SwiftUI

/// An exercise's main card: what it trains and what it needs.
struct LibraryExerciseHeader: View {
    let exercise: LibraryExercise
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            if showsName { Text(exercise.name).font(.title3.bold()) }
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text("Main muscle").font(.headline).foregroundStyle(.white.opacity(0.85))
                Text(list(exercise.primaryMuscles)).heroTitleStyle()
                if !exercise.secondaryMuscles.isEmpty {
                    Text("Also works \(list(exercise.secondaryMuscles).lowercased())")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Label(exercise.equipment.displayName, systemImage: "dumbbell.fill")
                    .accessibilityLabel("Equipment: \(exercise.equipment.displayName)")
                Label(exercise.level.capitalized, systemImage: "chart.bar.fill")
                    .accessibilityLabel("Level: \(exercise.level.capitalized)")
            }
            .font(.headline)
        }
        // Otherwise the list can cut off the last line of large text.
        .fixedSize(horizontal: false, vertical: true)
        .heroCard()
    }

    /// The bar cuts long names off, and its text doesn't grow.
    private var showsName: Bool { typeSize.isAccessibilitySize || exercise.name.count > 32 }

    private func list(_ muscles: [Muscle]) -> String {
        muscles.map(\.displayName).formatted(.list(type: .and))
    }
}
