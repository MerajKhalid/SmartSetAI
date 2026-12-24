import SwiftUI

/// Beebo's face during a workout, and a timer while resting.
struct ActivitySymbol: View {
    let isResting: Bool

    var body: some View {
        (isResting ? Image(systemName: "timer") : Image(.beebo))
            .foregroundStyle(.accent)
            .accessibilityLabel(isResting ? "Rest" : "Workout")
    }
}
