import SwiftUI

/// The heart rate, always at the top, and what's going on.
struct WorkoutStatus: View {
    let model: WatchWorkoutModel
    let title: String

    var body: some View {
        HStack {
            heartRate
            Spacer()
            Text(title).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private var heartRate: some View {
        Label {
            Text(model.heartRate.map(String.init) ?? "--")
        } icon: {
            Image(systemName: model.recordingFailed ? "heart.slash.fill" : "heart.fill")
                .foregroundStyle(.accent)
        }
        .font(.headline.monospacedDigit())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(heartRateLabel)
    }

    private var heartRateLabel: String {
        if let rate = model.heartRate { return "Heart rate \(rate)" }
        return model.recordingFailed ? "Heart rate not available" : "Measuring heart rate"
    }
}
