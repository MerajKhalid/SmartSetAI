import SwiftUI

struct RecoveryLink: Hashable {}

/// Where today's recovery score comes from.
struct RecoveryView: View {
    @Environment(RecoveryStore.self) private var recovery

    var body: some View {
        List {
            Section {
                RecoveryScoreCard(status: recovery.status)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            if let score = recovery.status.score {
                if let advice = score.advice {
                    Section { RecoveryAdviceLabel(advice: advice) }
                        .listRowBackground(Color.surface)
                }
                Section {
                    ForEach(score.measures, id: \.title) { RecoveryMeasureRow(measure: $0) }
                } header: {
                    SectionHeader("Based on")
                } footer: {
                    SectionFooter(
                        "A score out of 100 from simple rules of thumb, not medical advice. It "
                            + "never changes your suggested weights."
                    )
                }
                .listRowBackground(Color.surface)
            }
        }
        .listSectionSpacing(Theme.Space.l)
        .contentMargins(.top, Theme.Space.s, for: .scrollContent)
        .onBackdrop()
        .navigationTitle("Recovery")
        .refreshable { await recovery.refresh() }
    }
}
