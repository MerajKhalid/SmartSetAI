import SwiftUI

/// The main card until the first workout is saved.
struct QuickWorkoutCard: View {
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xl) {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text("Start a workout").heroTitleStyle()
                Text("Add exercises as you go.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
            Button("Quick Workout", systemImage: "bolt.fill", action: onStart)
                .buttonStyle(.primaryOnHero)
        }
        .heroCard()
    }
}
