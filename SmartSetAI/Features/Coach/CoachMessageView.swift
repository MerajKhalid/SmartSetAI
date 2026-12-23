import SwiftUI

struct CoachMessageView: View {
    let message: CoachMessage
    let viewModel: CoachViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message.text)
                .padding(12)
                .foregroundStyle(isUser ? Color.onAccent : Color.primary)
                .background(
                    isUser ? Color.accentColor : Color(.secondarySystemBackground),
                    in: .rect(cornerRadius: 16)
                )
                .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
                .accessibilityLabel("\(isUser ? "You" : "Coach"): \(message.text)")
            ForEach(message.cards) { card in
                CoachCardView(card: card, viewModel: viewModel)
            }
        }
    }

    private var isUser: Bool { message.sender == .user }
}

struct CoachCardView: View {
    let card: CoachCard
    let viewModel: CoachViewModel
    @AppStorage(WeightUnit.storageKey) private var unit = WeightUnit.regionDefault()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch card.content {
            case .recommendation(let exercise, let title, let reason):
                Text(exercise).font(.headline)
                if let title { Text(title) }
                Text(reason).font(.subheadline).foregroundStyle(.secondary)
            case .recovery(let advice):
                RecoveryAdviceLabel(advice: advice)
            case .set(let set):
                Text(set.exercise).font(.headline)
                Text("\(unit.format(kg: set.weightKg)) × \(set.reps)")
                actions(confirm: "Log", done: "Logged")
            case .plan(let plan):
                Text(plan.id == nil ? "New workout: \(plan.name)" : "Change \(plan.name)")
                    .font(.headline)
                if !plan.before.isEmpty {
                    exercises("Before", plan.before)
                    exercises("After", plan.after, comparedTo: plan.before)
                } else {
                    exercises(nil, plan.after, comparedTo: plan.after)
                }
                actions(confirm: "Apply", done: "Saved")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay { RoundedRectangle(cornerRadius: 16).stroke(.separator) }
    }

    /// - Parameter before: Marks what's different from this, so that a change the user didn't
    ///   ask for stands out. Nil for the old plan itself.
    private func exercises(
        _ title: String?, _ exercises: [PlannedExercise], comparedTo before: [PlannedExercise]? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let title { Text(title).font(.subheadline.bold()) }
            ForEach(exercises, id: \.name) { exercise in
                let isChanged = before.map { !$0.contains(exercise) } ?? false
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(exercise.name), ^[\(exercise.setCount) set](inflect: true)")
                        .bold(isChanged)
                    if isChanged {
                        Image(systemName: "pencil").accessibilityLabel("Changed")
                    }
                }
                if before != nil, let missing = viewModel.missingEquipment(for: exercise.name) {
                    Label(missing.needsText, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.warning)
                }
            }
        }
        .font(.subheadline)
    }

    @ViewBuilder
    private func actions(confirm: String, done: String) -> some View {
        switch card.state {
        case .waiting:
            Text("Not saved yet").font(.footnote).foregroundStyle(.secondary)
            HStack {
                Button(confirm) { viewModel.confirm(card) }.buttonStyle(.borderedProminent)
                Button("Dismiss") { viewModel.dismiss(card) }.buttonStyle(.bordered)
            }
        case .done:
            Label(done, systemImage: "checkmark.circle.fill").foregroundStyle(.done)
        case .dismissed:
            Text("Dismissed").foregroundStyle(.secondary)
        }
    }
}
