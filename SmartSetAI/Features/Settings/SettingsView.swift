import SwiftUI

struct SettingsView: View {
    @AppStorage(RepRange.suggestionsKey) private var suggests = true
    @AppStorage(RepRange.storageKey) private var range = RepRange.standard
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Suggest weight and reps", isOn: $suggests)
                    if suggests {
                        // Each limit stops at the other, so the range can't turn upside down.
                        Stepper(
                            "Lowest reps: \(range.low)", value: low,
                            in: RepRange.limits.lowerBound...range.high
                        )
                        Stepper(
                            "Highest reps: \(range.high)", value: high,
                            in: range.low...RepRange.limits.upperBound
                        )
                    }
                } header: {
                    Text("Suggestions")
                } footer: {
                    Text(suggests ? range.explanation : "Workouts only show what you did last time.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var low: Binding<Int> {
        Binding { range.low } set: { range = RepRange(low: $0, high: range.high) }
    }

    private var high: Binding<Int> {
        Binding { range.high } set: { range = RepRange(low: range.low, high: $0) }
    }
}
