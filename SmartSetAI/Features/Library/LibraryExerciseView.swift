import SwiftUI

struct LibraryExerciseView: View {
    let exercise: LibraryExercise
    let library: ExerciseLibrary
    @AppStorage(AvailableEquipment.storageKey) private var available = AvailableEquipment.everything

    var body: some View {
        List {
            Section {
                LibraryExerciseHeader(exercise: exercise)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            if !available[exercise.equipment] { substitutes }
            if !exercise.instructions.isEmpty {
                Section {
                    NumberedSteps(steps: exercise.instructions)
                } header: {
                    SectionHeader("How to do it")
                }
                .listRowBackground(Color.surface)
            }
        }
        .listSectionSpacing(Theme.Space.l)
        .contentMargins(.top, Theme.Space.s, for: .scrollContent)
        .onBackdrop()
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
            SectionHeader("Try instead")
        } footer: {
            if options.isEmpty { SectionFooter("Nothing similar works with the equipment you have.") }
        }
        .listRowBackground(Color.surface)
    }
}
