import SwiftUI

struct CoachInputBar: View {
    @Bindable var viewModel: CoachViewModel
    /// Owned by the screen, because the bar can't close the keyboard by itself.
    let isTyping: FocusState<Bool>.Binding

    var body: some View {
        HStack(alignment: .bottom, spacing: Theme.Space.s) {
            TextField("Ask your coach", text: $viewModel.draft, axis: .vertical)
                .lineLimit(1...4)
                .focused(isTyping)
                .accessibilityIdentifier("coachField")
                .padding(.horizontal, Theme.Space.l)
                .padding(.vertical, Theme.Space.s)
                .frame(minHeight: Theme.minTapSize)
                .background(.surface, in: .rect(cornerRadius: Theme.cardRadius))
            Button("Send", systemImage: "arrow.up", action: send)
                .labelStyle(.iconOnly)
                .font(.headline)
                .foregroundStyle(viewModel.canSend ? AnyShapeStyle(.onAccent) : AnyShapeStyle(.secondary))
                .frame(width: Theme.minTapSize, height: Theme.minTapSize)
                .background(viewModel.canSend ? Color.accent : Color.surface, in: .circle)
                .disabled(!viewModel.canSend)
                // The circle doesn't grow, so neither does the arrow.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.vertical, Theme.Space.s)
        .background { Color.backdropBase.ignoresSafeArea(edges: .bottom) }
    }

    private func send() {
        viewModel.send()
        isTyping.wrappedValue = false
    }
}
