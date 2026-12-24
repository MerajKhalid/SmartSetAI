import SwiftUI

/// The weight to use next and why, shaped like the set rows it fills in.
struct SuggestionRow: View {
    let recommendation: Recommendation
    let unit: WeightUnit
    let exerciseName: String
    let canUse: Bool
    let onUse: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Large text needs the whole width, so the button goes below it.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Space.s))
            : AnyLayout(HStackLayout(spacing: Theme.Space.l))
        layout {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                if let weightKg = recommendation.weightKg, let title = recommendation.title(unit: unit) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(recommendation.isForNextSet ? "Next set" : "Suggested")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.accent)
                        StatBlock(
                            value: unit.number(kg: weightKg), label: unit.rawValue, font: .figure
                        )
                    }
                    // VoiceOver reads the full advice, such as "Next set: stay at 135 lb".
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(title)
                    .accessibilityAddTraits(.isStaticText)
                }
                Text(recommendation.reasonText(unit: unit))
                    .font(.subheadline)
                    .foregroundStyle(Color.primary.opacity(0.75))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if canUse {
                Button(action: onUse) {
                    Text("Use")
                        .font(.headline)
                        .foregroundStyle(.onAccent)
                        .padding(.horizontal, Theme.Space.l)
                        .frame(minHeight: Theme.minTapSize)
                        .background(.accent, in: .capsule)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Use suggestion, \(exerciseName)")
            }
        }
        .padding(.horizontal, Theme.Space.l)
        // Kept short, so the keyboard leaves room for the sets below.
        .padding(.vertical, Theme.Space.s)
        .background(.accent.opacity(0.14), in: .rect(cornerRadius: Theme.radius + Theme.Space.s))
        .listRowInsets(.init(
            top: Theme.Space.xs, leading: Theme.Space.s,
            bottom: Theme.Space.xs, trailing: Theme.Space.s
        ))
    }
}
