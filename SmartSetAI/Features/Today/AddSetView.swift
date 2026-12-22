import SwiftUI

struct AddSetView: View {
    @State private var viewModel: AddSetViewModel
    @Environment(\.dismiss) private var dismiss
    private let onSaved: () -> Void

    init(repository: any WorkoutRepository, unit: WeightUnit, onSaved: @escaping () -> Void) {
        _viewModel = State(initialValue: AddSetViewModel(repository: repository, unit: unit))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    TextField("Exercise name", text: $viewModel.exerciseName)
                        .textInputAutocapitalization(.words)
                    ForEach(viewModel.suggestions, id: \.self) { name in
                        Button(name) { viewModel.exerciseName = name }
                    }
                }
                Section {
                    LabeledContent("Weight (\(viewModel.unit.rawValue))") {
                        TextField("0", text: $viewModel.weightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("weightField")
                    }
                    LabeledContent("Reps") {
                        TextField("0", text: $viewModel.repsText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("repsField")
                    }
                } header: {
                    Text("Set")
                } footer: {
                    Text("For bodyweight exercises, enter 0 for the weight.")
                }
                Section {
                    Picker("Last rep difficulty", selection: $viewModel.lastRepDifficulty) {
                        Text("Skip").tag(Int?.none)
                        ForEach(1...10, id: \.self) { Text("\($0)").tag(Int?.some($0)) }
                    }
                } footer: {
                    Text("How hard was the last rep? 10 means you couldn't have done another.")
                }
            }
            .navigationTitle("Add Set")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if viewModel.save() {
                            onSaved()
                            dismiss()
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
        }
    }
}
