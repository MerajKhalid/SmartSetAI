import SwiftUI

/// The weight and reps of the next set.
struct WatchSetForm: View {
    let unit: WeightUnit
    let onDone: (_ weightKg: Double, _ reps: Int) -> Void
    private let planned: SetInput
    @State private var weightSteps = 0.0
    @State private var repSteps = 0.0
    @FocusState private var focus: Field?

    private enum Field { case weight, reps }

    init(
        set: WorkoutSnapshot.SetItem, unit: WeightUnit,
        onDone: @escaping (_ weightKg: Double, _ reps: Int) -> Void
    ) {
        self.unit = unit
        self.onDone = onDone
        planned = SetInput(set, unit: unit)
    }

    private var input: SetInput { planned.turned(weightSteps: weightSteps, repSteps: repSteps) }

    var body: some View {
        VStack(spacing: Theme.Space.s) {
            HStack(spacing: Theme.Space.s) {
                CrownNumber(
                    title: "Weight", text: unit.number(kg: input.weightKg), unit: unit.rawValue,
                    steps: $weightSteps, limits: planned.weightStepLimits,
                    isFocused: focus == .weight
                )
                .focused($focus, equals: .weight)
                CrownNumber(
                    title: "Reps", text: input.reps.formatted(),
                    unit: input.reps == 1 ? "rep" : "reps",
                    steps: $repSteps, limits: planned.repStepLimits, isFocused: focus == .reps
                )
                .focused($focus, equals: .reps)
            }
            Button("Done") { onDone(input.weightKg, input.reps) }
                .buttonStyle(.primary)
                .disabled(input.reps == 0)
        }
        // So the crown works right away.
        .onAppear { focus = .weight }
    }
}
