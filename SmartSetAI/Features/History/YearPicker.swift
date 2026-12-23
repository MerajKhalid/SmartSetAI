import SwiftUI

struct YearPicker: View {
    let years: [Int]
    @Binding var year: Int

    var body: some View {
        Menu {
            Picker("Year", selection: $year) {
                // Made into text here, as a number would be shown as "2,026".
                ForEach(years, id: \.self) { Text(verbatim: String($0)) }
            }
        } label: {
            HStack(spacing: Theme.Space.s) {
                Text(verbatim: String(year)).font(.figure)
                Image(systemName: "chevron.down").font(.headline)
            }
            .foregroundStyle(.accent)
            .padding(.horizontal, Theme.Space.l)
            .frame(minHeight: Theme.minTapSize)
            .background(.surface, in: .capsule)
        }
        .accessibilityLabel("Year")
        .accessibilityValue(String(year))
    }
}
