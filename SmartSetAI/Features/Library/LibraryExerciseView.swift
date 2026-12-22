import SwiftUI

struct LibraryExerciseView: View {
    let exercise: LibraryExercise
    let library: ExerciseLibrary
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        List {
            if !available[exercise.equipment] { substitutes }
            Section {
                LabeledContent("Main muscle", value: list(exercise.primaryMuscles))
                if !exercise.secondaryMuscles.isEmpty {
                    LabeledContent("Also works", value: list(exercise.secondaryMuscles))
                }
                LabeledContent("Equipment", value: exercise.equipment.displayName)
                LabeledContent("Level", value: exercise.level.capitalized)
            }
            if !exercise.instructions.isEmpty {
                Section("How to do it") {
                    ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(index + 1).").foregroundStyle(.secondary)
                            Text(step)
                        }
                    }
                }
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var substitutes: some View {
        let options = library.substitutes(for: exercise, available: available)
        return Section {
            NeedsEquipmentLabel(equipment: exercise.equipment)
            ForEach(options) { option in
                NavigationLink(value: option) {
                    LibraryExerciseRow(exercise: option, available: available)
                }
            }
        } header: {
            Text("Try instead")
        } footer: {
            if options.isEmpty { Text("Nothing similar works with the equipment you have.") }
        }
    }

    private func list(_ muscles: [Muscle]) -> String {
        muscles.map(\.displayName).formatted(.list(type: .and))
    }
}
