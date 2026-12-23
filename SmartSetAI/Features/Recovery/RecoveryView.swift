import SwiftUI

struct RecoveryLink: Hashable {}

/// Where today's recovery score comes from.
struct RecoveryView: View {
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        List {
            Section {
                LabeledContent("Today", value: recovery.status.summary)
            } footer: {
                if let explanation = recovery.status.explanation { Text(explanation) }
            }
            if let score = recovery.status.score {
                if let advice = score.advice {
                    Section { RecoveryAdviceLabel(advice: advice) }
                }
                Section {
                    ForEach(score.measures, id: \.title) { measure in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(measure.title).font(.headline)
                            Text(measure.detail).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text("Based on")
                } footer: {
                    Text(
                        "A score out of 100 from simple rules of thumb, not medical advice. It "
                            + "never changes your suggested weights."
                    )
                }
            }
        }
        .navigationTitle("Recovery")
        .refreshable { await recovery.refresh() }
    }
}

/// Has no button on purpose: whether to go lighter is up to the user.
struct RecoveryAdviceLabel: View {
    let advice: String

    var body: some View {
        Label(advice, systemImage: "bed.double")
            .font(.subheadline)
            .accessibilityIdentifier("recoveryAdvice")
    }
}
