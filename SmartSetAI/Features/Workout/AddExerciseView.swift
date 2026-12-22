import SwiftUI

struct AddExerciseView: View {
    let exerciseNames: [String]
    let onAdd: (String) -> Void

    @State private var name = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Exercise name", text: $name)
                        .textInputAutocapitalization(.words)
                    Button("Add") { add(name) }
                        .disabled(trimmedName.isEmpty)
                }
                if !suggestions.isEmpty {
                    Section("Saved exercises") {
                        ForEach(suggestions, id: \.self) { saved in
                            Button(saved) { add(saved) }
                        }
                    }
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var suggestions: [String] {
        trimmedName.isEmpty
            ? exerciseNames
            : exerciseNames.filter { $0.localizedCaseInsensitiveContains(trimmedName) }
    }

    private func add(_ name: String) {
        onAdd(name)
        dismiss()
    }
}
