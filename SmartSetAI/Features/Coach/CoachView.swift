import SwiftUI

struct CoachView: View {
    @State private var viewModel: CoachViewModel
    @FocusState private var isTyping: Bool
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(repository: any WorkoutRepository, recovery: RecoveryStore) {
        let toolbox = CoachToolbox(repository: repository, recovery: { recovery.status })
        _viewModel = State(initialValue: CoachViewModel(
            toolbox: toolbox, model: CoachModelFactory.make(toolbox: toolbox), pace: .natural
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
            .background(Backdrop())
            .hidesBarTitle("Coach")
            .errorAlert($viewModel.errorMessage)
            .onAppear { viewModel.load() }
            .onChange(of: reduceMotion, initial: true) {
                viewModel.pace = reduceMotion ? .withoutTyping : .natural
            }
            // Apple Intelligence may have been turned on in the Settings app.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.load() }
            }
        }
    }

    private var chat: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Space.l) {
                ScreenHeader(title: "Coach")
                if viewModel.messages.isEmpty {
                    CoachWelcome { viewModel.ask($0) }
                }
                ForEach(viewModel.messages) { message in
                    CoachMessageView(message: message, viewModel: viewModel)
                }
                if viewModel.isThinking {
                    HStack(spacing: Theme.Space.s) {
                        ProgressView()
                        Text("Thinking…").foregroundStyle(Color.primary.opacity(0.75))
                    }
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.bottom, Theme.Space.l)
        }
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) { CoachInputBar(viewModel: viewModel, isTyping: $isTyping) }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Chat", systemImage: "square.and.pencil", action: viewModel.newChat)
                    .disabled(viewModel.messages.isEmpty)
            }
        }
    }
}
