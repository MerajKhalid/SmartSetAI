import SwiftUI

/// Column widths shared by the heading and the rows, so they line up.
private enum Column {
    static let number: CGFloat = 28
    static let difficulty: CGFloat = 64
    static let done: CGFloat = 44
}

struct SetHeaderRow: View {
    let unit: WeightUnit

    var body: some View {
        HStack(spacing: 8) {
            Text("Set").frame(width: Column.number)
            Text(unit.rawValue).frame(maxWidth: .infinity)
            Text("Reps").frame(maxWidth: .infinity)
            Text("Last rep").frame(width: Column.difficulty)
            Text("Done").frame(width: Column.done)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }
}

struct SetEditorRow: View {
    let number: Int
    let exerciseName: String
    let set: SetDraft
    let viewModel: WorkoutViewModel
    let focus: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 8) {
            Text("\(number)")
                .foregroundStyle(.secondary)
                .frame(width: Column.number)
            field("Weight", text: set.weightText, keyboard: .decimalPad) {
                viewModel.setWeight($0, forSet: set.id)
            }
            field("Reps", text: set.repsText, keyboard: .numberPad) {
                viewModel.setReps($0, forSet: set.id)
            }
            Menu {
                Picker("Last rep difficulty", selection: difficulty) {
                    Text("Skip").tag(Int?.none)
                    ForEach(1...10, id: \.self) { Text("\($0)").tag(Int?.some($0)) }
                }
            } label: {
                Text(set.lastRepDifficulty.map { "\($0)/10" } ?? "–")
                    .frame(width: Column.difficulty, height: 36)
            }
            .accessibilityLabel(label("Last rep difficulty"))
            Button {
                viewModel.toggleCompleted(set: set.id)
            } label: {
                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(set.isCompleted ? .green : .secondary)
                    .frame(width: Column.done, height: 36)
            }
            // Without this, tapping anywhere in the row would press the button.
            .buttonStyle(.borderless)
            .disabled(!set.isValid && !set.isCompleted)
            .accessibilityLabel(label("Done"))
            .accessibilityAddTraits(set.isCompleted ? .isSelected : [])
        }
    }

    private var difficulty: Binding<Int?> {
        Binding(
            get: { set.lastRepDifficulty },
            set: { viewModel.setDifficulty($0, forSet: set.id) }
        )
    }

    private func field(
        _ name: String, text: String, keyboard: UIKeyboardType,
        onChange: @escaping (String) -> Void
    ) -> some View {
        TextField("0", text: Binding(get: { text }, set: onChange))
            .keyboardType(keyboard)
            .multilineTextAlignment(.center)
            .focused(focus)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 8))
            .accessibilityLabel(label(name))
    }

    private func label(_ name: String) -> String {
        "\(name), \(exerciseName) set \(number)"
    }
}
