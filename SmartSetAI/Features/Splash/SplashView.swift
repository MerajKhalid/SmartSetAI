import SwiftUI

/// Beebo climbs up behind the name of the app. The app loads underneath, so this never makes it
/// slower, and a tap skips it. The system's launch screen has the same color, so the two look like one.
struct SplashView: View {
    let finish: () -> Void
    @State private var showsName = false
    @State private var rise: CGFloat = 0
    @State private var line: CGFloat = 0
    @State private var isHappy = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    static let launchArgument = "-showSplash"

    /// UI tests skip it, unless they ask for it.
    static func isWanted(arguments: [String]) -> Bool {
        !arguments.contains("-uiTesting") || arguments.contains(launchArgument)
    }

    var body: some View {
        Button(action: finish) {
            GeometryReader { screen in
                SplashLogo(
                    showsName: showsName, rise: rise, isHappy: isHappy, line: line,
                    width: min(screen.size.width - 2 * Theme.Space.l, 520)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.splashBackground)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .ignoresSafeArea()
        .accessibilityLabel("SmartSetAI")
        .accessibilityHint("Skips to the app")
        .accessibilityIdentifier("splash")
        // iOS can start the app in the background, where nobody would see this.
        .task(id: scenePhase == .active) {
            guard scenePhase == .active else { return }
            await play()
        }
    }

    private func play() async {
        do {
            if reduceMotion {
                (rise, line, isHappy) = (1, 1, true)
                withAnimation(.easeOut(duration: 0.3)) { showsName = true }
                try await Task.sleep(for: .seconds(1.3))
            } else {
                withAnimation(.easeOut(duration: 0.3)) { showsName = true }
                try await Task.sleep(for: .seconds(0.25))
                withAnimation(.smooth(duration: 0.55)) { rise = 1 }
                withAnimation(.easeInOut(duration: 0.8)) { line = 1 }
                try await Task.sleep(for: .seconds(0.7))
                withAnimation(.smooth(duration: 0.25)) { isHappy = true }
                try await Task.sleep(for: .seconds(0.9))
            }
            finish()
        } catch {
            // The app was left halfway, so don't show the rest when the user comes back.
            finish()
        }
    }
}
