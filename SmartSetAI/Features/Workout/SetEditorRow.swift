import SwiftUI

/// One set. The whole row turns green when it's done, and its numbers can still be changed.
struct SetEditorRow: View {
    let number: Int
    let exerciseName: String
    let set: SetDraft
    let isNext: Bool
    let viewModel: WorkoutViewModel
    let focus: FocusState<SetField?>.Binding
    /// Goes up when Done is tapped too early, to vibrate and point out what's missing.
    @State private var missedTaps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            fields
            if let formText = set.formText {
                Text(formText)
                    .font(.caption)
                    .foregroundStyle(set.isCompleted ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                    .padding(.leading, SetColumn.number + Theme.Space.s)
            }
        }
        .padding(Theme.Space.s)
        // Any larger, and three digits wouldn't fit next to the reps.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .background { rowFill }
        .animation(.smooth(duration: 0.35), value: set.isCompleted)
        .animation(.snappy, value: isNext)
        .sensoryFeedback(.warning, trigger: missedTaps)
        .listRowInsets(.init(
            top: Theme.Space.xs, leading: Theme.Space.s,
            bottom: Theme.Space.xs, trailing: Theme.Space.s
        ))
    }

    /// Green sweeps across from the Done button. With Reduce Motion it only fades in.
    private var rowFill: some View {
        ZStack {
            shape.strokeBorder(.accent, lineWidth: 2).opacity(isNext ? 1 : 0)
            Rectangle()
                .fill(.doneFill)
                .scaleEffect(x: set.isCompleted || reduceMotion ? 1 : 0, anchor: .trailing)
                .opacity(set.isCompleted ? 1 : 0)
        }
        .clipShape(shape)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Theme.radius + Theme.Space.s) }

    private var fields: some View {
        HStack(spacing: Theme.Space.s) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(set.isCompleted ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                .frame(width: SetColumn.number)
            field(
                "Weight", text: set.weightText, prompt: viewModel.unit.rawValue,
                keyboard: .decimalPad, id: .weight(set.id), isMissing: set.weightKg == nil
            ) {
                viewModel.setWeight($0, forSet: set.id)
            }
            field(
                "Reps", text: set.repsText, prompt: "reps",
                keyboard: .numberPad, id: .reps(set.id), isMissing: set.reps == nil
            ) {
                viewModel.setReps($0, forSet: set.id)
            }
            Button(action: toggle) {
                Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title)
                    .foregroundStyle(doneColor)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: SetColumn.done, height: SetColumn.done)
                    .contentShape(.rect)
            }
            // Without this, tapping anywhere in the row would press the button.
            .buttonStyle(.borderless)
            .accessibilityLabel(label("Done"))
            .accessibilityAddTraits(set.isCompleted ? .isSelected : [])
        }
    }

    private var doneColor: Color {
        if set.isCompleted { return .white }
        return set.isValid ? .accent : .secondary
    }

    /// Always answers a tap: the set is marked, or the keyboard opens where a number is missing.
    private func toggle() {
        if let missing = viewModel.toggleCompleted(set: set.id) {
            missedTaps += 1
            focus.wrappedValue = missing
        } else {
            focus.wrappedValue = nil
        }
    }

    private func field(
        _ name: String, text: String, prompt: String, keyboard: UIKeyboardType,
        id: SetField, isMissing: Bool, onChange: @escaping (String) -> Void
    ) -> some View {
        // A word rather than "0", which looks like a number that's already filled in.
        TextField(prompt, text: Binding(get: { text }, set: onChange))
            .keyboardType(keyboard)
            .multilineTextAlignment(.center)
            .font(text.isEmpty ? .headline : .figure)
            .foregroundStyle(set.isCompleted ? Color.white : Color.primary)
            .focused(focus, equals: id)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                .quaternary.opacity(set.isCompleted ? 0 : 0.6), in: .rect(cornerRadius: Theme.radius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(.warning, lineWidth: 2)
                    .opacity(missedTaps > 0 && isMissing ? 1 : 0)
            }
            .accessibilityLabel(label(name))
    }

    private func label(_ name: String) -> String {
        "\(name), \(exerciseName) set \(number)"
    }
}
