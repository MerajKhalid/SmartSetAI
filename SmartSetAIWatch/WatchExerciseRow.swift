import SwiftUI

struct WatchExerciseRow: View {
    let exercise: WorkoutSnapshot.ExerciseItem

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(exercise.name).font(.headline)
                if isDone {
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.done)
                        .accessibilityHidden(true)
                }
            }
            if !exercise.sets.isEmpty { SetBars(sets: exercise.sets) }
        }
        .padding(.vertical, Theme.Space.xs)
    }

    private var isDone: Bool {
        !exercise.sets.isEmpty && exercise.sets.allSatisfy(\.isCompleted)
    }
}
