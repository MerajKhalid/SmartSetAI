import SwiftUI

struct SettingsView: View {
    @AppStorage(RepRange.suggestionsKey) private var suggests = true
    @AppStorage(RepRange.storageKey) private var range = RepRange.standard
    @AppStorage(RestSettings.isOnKey) private var timesRest = true
    @AppStorage(RestSettings.secondsKey) private var restSeconds = RestSettings.standardSeconds
    @Environment(\.dismiss) private var dismiss
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Toggle("Suggest weights", isOn: $suggests)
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
                        SectionHeader("Suggestions")
                    } footer: {
                        SectionFooter(suggests ? range.explanation : "Workouts only show what you did last time.")
                    }
                    Section {
                        Toggle("Rest timer", isOn: $timesRest)
                        if timesRest {
                            Stepper(
                                "Rest for \(RestSettings.text(seconds: restSeconds))",
                                value: $restSeconds, in: RestSettings.limits, step: RestSettings.step
                            )
                        }
                    } header: {
                        SectionHeader("Rest")
                    } footer: {
                        SectionFooter(
                            timesRest
                                ? "Starts when you mark a set done. You can also change it while resting."
                                : "Nothing happens when you mark a set done."
                        )
                    }
                    Section {
                        Toggle("Connect Apple Health", isOn: connected)
                            .disabled(!recovery.isSupported)
                    } header: {
                        SectionHeader("Recovery")
                    } footer: {
                        SectionFooter(
                            recovery.isSupported
                                ? "Optional. Reads your sleep, heart rate and workouts, including from "
                                    + "an Apple Watch, to show how recovered you are. It only gives "
                                    + "advice, and nothing leaves this iPhone."
                                : "This device doesn't have Apple Health."
                        )
                    }
                    #if DEBUG
                    Section {
                        NavigationLink("Record Body Positions") { PoseRecorderView() }
                    } header: {
                        SectionHeader("Development only")
                    }
                    #endif
                }
                .listRowBackground(Color.surface)
            }
            // Green is only for what's done.
            .tint(.accent)
            .onBackdrop()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var connected: Binding<Bool> {
        Binding { recovery.isConnected } set: { recovery.setConnected($0) }
    }

    private var low: Binding<Int> {
        Binding { range.low } set: { range = RepRange(low: $0, high: range.high) }
    }

    private var high: Binding<Int> {
        Binding { range.high } set: { range = RepRange(low: range.low, high: $0) }
    }
}
