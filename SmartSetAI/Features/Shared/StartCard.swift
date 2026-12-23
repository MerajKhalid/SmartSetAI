import SwiftUI

/// The main card of a workout that can be started: how much it is, and the Start button.
struct StartCard: View {
    let exercises: [PlannedExercise]
    let canStart: Bool
    /// Shown while it can be started.
    var note: LocalizedStringKey?
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            FlowingFigures {
                StatBlock(
                    value: exercises.count.formatted(),
                    label: exercises.count == 1 ? "exercise" : "exercises",
                    labelColor: .white.opacity(0.85)
                )
                StatBlock(
                    value: setCount.formatted(), label: setCount == 1 ? "set" : "sets",
                    labelColor: .white.opacity(0.85)
                )
            }
            Button("Start Workout", systemImage: "play.fill", action: onStart)
                .buttonStyle(.primaryOnHero)
                .disabled(!canStart)
            if !canStart {
                footnote("Finish your current workout before starting another.")
            } else if let note {
                footnote(note)
            }
        }
        .heroCard()
    }

    private var setCount: Int { exercises.reduce(0) { $0 + $1.setCount } }

    private func footnote(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.subheadline).foregroundStyle(.white.opacity(0.85))
    }
}
