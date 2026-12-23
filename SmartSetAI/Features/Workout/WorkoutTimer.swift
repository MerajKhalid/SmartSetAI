import SwiftUI

/// Counts up from the start time. It keeps no running clock, so it stays right even if the
/// app is closed during the workout.
struct WorkoutTimer: View {
    let startedAt: Date
    var color = Color.accent

    var body: some View {
        Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            .monospacedDigit()
            .foregroundStyle(color)
            .accessibilityIdentifier("workoutTimer")
    }
}
