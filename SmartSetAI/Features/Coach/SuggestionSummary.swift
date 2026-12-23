import SwiftUI

/// What to lift next and why, in the progression engine's own words.
struct SuggestionSummary: View {
    let exercise: String
    /// For example "Use 140 lb". Nil when there's no weight to suggest.
    let title: String?
    let reason: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(exercise).font(.headline)
            if let title { Text(title).font(.figure).foregroundStyle(.accent) }
            Text(reason).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
