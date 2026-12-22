import SwiftUI

struct NewWorkoutView: View {
    let savedNames: [String]
    let onStart: (String) -> Void

    @State private var name = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("New workout") {
                    TextField("Name, such as Push Day", text: $name)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("workoutNameField")
                    Button("Start Workout") { start(name) }
                }
                if !savedNames.isEmpty {
                    Section {
                        ForEach(savedNames, id: \.self) { saved in
                            Button(saved, systemImage: "arrow.clockwise") { start(saved) }
                        }
                    } header: {
                        Text("Do one again")
                    } footer: {
                        Text("Starts with the same exercises, and the weights from last time.")
                    }
                }
            }
            .navigationTitle("Start Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func start(_ name: String) {
        dismiss()
        onStart(name)
    }
}
