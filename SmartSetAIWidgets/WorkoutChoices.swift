import SwiftUI
import WidgetKit

/// Saved workouts to start with one tap. The first hasn't been done for the longest, so it's the
/// main one.
struct WorkoutChoices: View {
    let saved: [WidgetContent.Saved]

    private var rows: [[WidgetContent.Saved]] {
        let shown = Array(saved.prefix(WidgetContent.maxSaved))
        return stride(from: 0, to: shown.count, by: 2).map { Array(shown[$0..<min($0 + 2, shown.count)]) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            HStack {
                Text("Next workout")
                    .font(.title3.bold().width(.expanded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                WidgetBeebo()
            }
            .frame(height: 34)
            ForEach(rows, id: \.first?.id) { row in
                HStack(spacing: Theme.Space.s) {
                    ForEach(row) { workout in
                        Link(destination: AppLink.start(savedWorkout: workout.id).url) {
                            WidgetButtonLabel(text: workout.name, isMain: workout == saved.first)
                                // The space between the buttons can be tapped too, as they're
                                // a little shorter than 44 points.
                                .padding(.vertical, Theme.Space.xs)
                                .contentShape(.rect)
                        }
                        .accessibilityLabel("Start \(workout.name)")
                    }
                }
                .frame(maxHeight: 56)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
