import SwiftUI

struct SavedWorkoutsFolderCard: View {
    let count: Int
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Theme.Space.l) {
                IconCircle(systemImage: "folder.fill")
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text("Saved Workouts").font(.title3.bold())
                    Text(count == 0 ? "None yet" : "^[\(count) workout](inflect: true)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier("savedWorkoutsFolder")
    }
}
