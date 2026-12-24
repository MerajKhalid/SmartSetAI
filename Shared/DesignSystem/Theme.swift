import SwiftUI

/// Sizes shared by the iPhone app, the Watch app and the widgets. Colors are in
/// Design.xcassets, and Xcode turns them into `.accent`, `.onAccent`, `.done` and `.warning`.
/// `.quiet` is the gray for details, because the system's is too faint on white.
enum Theme {
    static let radius: CGFloat = 8
    /// For large cards that float over the backdrop, to match the system's list sections.
    static let cardRadius: CGFloat = 24
    static let minTapSize: CGFloat = 44
    #if os(watchOS)
    static let mainButtonHeight: CGFloat = 44
    #else
    static let mainButtonHeight: CGFloat = 56
    #endif

    /// An 8 point grid, with one half step.
    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }
}

/// Built on system text styles, so they follow the user's text size.
extension Font {
    /// The one number a screen is about.
    static let hero = Font.system(.largeTitle, weight: .bold)
        .width(.expanded).scaled(by: 1.5).monospacedDigit()
    /// Other numbers that should stand out.
    static let figure = Font.system(.title2, weight: .bold)
        .width(.expanded).monospacedDigit()
    /// The name on a hero card.
    static let heroTitle = Font.system(.title, weight: .bold).width(.expanded)
}

extension View {
    /// The name on a hero card. Wide letters need tighter spacing at this size.
    func heroTitleStyle() -> some View { font(.heroTitle).tracking(-0.5) }
}
