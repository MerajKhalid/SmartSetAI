import SwiftUI

struct CoachView: View {
    @State private var viewModel: CoachViewModel
    @FocusState private var isTyping: Bool
    @Environment(\.scenePhase) private var scenePhase

    private static let starters = [
        "What did I do in my last workout?",
        "What weight should I use for squats?",
        "Make me a dumbbell leg workout",
    ]

    init(repository: any WorkoutRepository, recovery: RecoveryStore) {
        let toolbox = CoachToolbox(repository: repository, recovery: { recovery.status })
        _viewModel = State(initialValue: CoachViewModel(
            toolbox: toolbox, model: CoachModelFactory.make(toolbox: toolbox)
        ))
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.availability == .available {
                    chat
                } else {
                    CoachFallbackView(
                        availability: viewModel.availability, suggestions: viewModel.suggestions
                    )
                }
            }
            .navigationTitle("Coach")
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
            // Apple Intelligence may have been turned on in the Settings app.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.load() }
            }
        }
    }

    private var chat: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if viewModel.messages.isEmpty { welcome }
                ForEach(viewModel.messages) { message in
                    CoachMessageView(message: message, viewModel: viewModel)
                }
                if viewModel.isThinking {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Thinking…").foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
        }
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) { inputBar }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Chat", systemImage: "square.and.pencil") { viewModel.newChat() }
                    .disabled(viewModel.messages.isEmpty)
            }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ask about your training, log a set, or plan a workout.")
            Text("Everything stays on this iPhone. The coach can make mistakes, so check what it says.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            ForEach(Self.starters, id: \.self) { question in
                Button(question) { viewModel.ask(question) }
                    .buttonStyle(.bordered)
            }
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom) {
            TextField("Ask your coach", text: $viewModel.draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)
                .focused($isTyping)
                .accessibilityIdentifier("coachField")
            Button("Send", systemImage: "arrow.up.circle.fill") {
                viewModel.send()
                isTyping = false
            }
            .labelStyle(.iconOnly)
            .font(.title)
            .disabled(!viewModel.canSend)
        }
        .padding()
        .background(.bar)
    }
}
