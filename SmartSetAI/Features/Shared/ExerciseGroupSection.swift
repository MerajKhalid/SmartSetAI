import SwiftData
import SwiftUI

/// Identifies the exercise to open on the detail screen.
struct ExerciseLink: Hashable {
    let id: PersistentIdentifier
    let name: String
}

/// One exercise and its sets. Tapping the name opens the exercise's detail screen.
struct ExerciseGroupSection: View {
    let group: ExerciseGroup
    let unit: WeightUnit
    var onDelete: ((PersistentIdentifier) -> Void)?

    var body: some View {
        Section {
            NavigationLink(value: ExerciseLink(id: group.id, name: group.name)) {
                Text(group.name).font(.headline)
            }
            ForEach(group.rows) { row in
                SetRowView(row: row, unit: unit)
                    .swipeActions {
                        if let onDelete {
                            Button("Delete", role: .destructive) { onDelete(row.id) }
                        }
                    }
            }
        }
    }
}
