import SwiftUI

struct CoachCardView: View {
    let card: CoachCard
    let viewModel: CoachViewModel
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            switch card.content {
            case .recommendation(let exercise, let title, let reason):
                SuggestionSummary(exercise: exercise, title: title, reason: reason)
            case .recovery(let advice):
                RecoveryAdviceLabel(advice: advice)
            case .set(let set):
                Text(set.exercise).font(.title3.bold())
                FlowingFigures {
                    StatBlock(value: unit.number(kg: set.weightKg), label: unit.rawValue)
                    StatBlock(value: set.reps.formatted(), label: set.reps == 1 ? "rep" : "reps")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(unit.format(kg: set.weightKg)) × \(set.reps)")
                .accessibilityAddTraits(.isStaticText)
                CoachCardActions(card: card, viewModel: viewModel, confirm: "Log", done: "Logged")
            case .plan(let plan):
                Text(plan.id == nil ? "New workout: \(plan.name)" : "Change \(plan.name)")
                    .font(.title3.bold())
                if !plan.before.isEmpty {
                    PlannedExerciseList(
                        title: "Before", exercises: plan.before, before: nil, viewModel: viewModel
                    )
                }
                PlannedExerciseList(
                    title: plan.before.isEmpty ? nil : "After", exercises: plan.after,
                    before: plan.before.isEmpty ? plan.after : plan.before, viewModel: viewModel
                )
                CoachCardActions(card: card, viewModel: viewModel, confirm: "Apply", done: "Saved")
            }
        }
        .card()
    }
}
