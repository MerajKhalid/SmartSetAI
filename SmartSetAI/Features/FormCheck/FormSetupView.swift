import SwiftUI

struct FormSetupView: View {
    let guide: FormGuide
    let onStart: () -> Void

    var body: some View {
        List {
            Section {
                NumberedSteps(steps: guide.steps)
            } header: {
                SectionHeader("Set up your phone")
            }
            .listRowBackground(Color.surface)
            Section {
                Button("Start", action: onStart)
                    .buttonStyle(.primary)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            } footer: {
                SectionFooter(
                    "No video is saved, and nothing leaves this iPhone. The form check is a rough "
                        + "guide and can make mistakes. Stop if something hurts."
                )
            }
        }
        .onBackdrop()
    }
}
