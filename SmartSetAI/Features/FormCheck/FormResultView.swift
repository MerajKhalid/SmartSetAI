import SwiftUI

/// How the set went, to use or try again.
struct FormResultView: View {
    let result: FormResult
    let setNumber: Int
    let onUse: () -> Void
    let onRetry: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    StatBlock(
                        value: result.reps.formatted(), label: result.reps == 1 ? "rep" : "reps",
                        labelColor: .white.opacity(0.85)
                    )
                    if let score = result.score {
                        StatBlock(
                            value: score.formatted(),
                            // The card below is titled Form, so large text can leave that out.
                            label: typeSize.isAccessibilitySize ? "out of 100" : "out of 100 for form",
                            font: .figure,
                            labelColor: .white.opacity(0.85)
                        )
                    } else {
                        Text("No reps were seen. Check that your whole body is in view.")
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .heroCard()
                if result.reps > 0 { advice }
                VStack(spacing: Theme.Space.s) {
                    Button("Use for Set \(setNumber)", action: onUse)
                        .buttonStyle(.primary)
                        .disabled(result.reps == 0)
                    Button("Try Again", action: onRetry).buttonStyle(.secondary)
                }
                SectionFooter("This fills in the reps. Check them, then mark the set done yourself.")
            }
            .padding(Theme.Space.l)
        }
    }

    private var advice: some View {
        let lines = FormText.advice(for: result)
        return VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Form").font(.title3.bold())
            ForEach(lines, id: \.self) { line in
                Label {
                    Text(line)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.warning)
                }
            }
            if lines.isEmpty {
                Label {
                    Text("No problems seen.")
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.done)
                }
            }
        }
        .card()
    }
}
