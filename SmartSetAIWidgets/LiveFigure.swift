import SwiftUI

extension View {
    /// The app's bold, wide numbers for a running timer. A widget's timer ignores a weight that's
    /// part of the font, so it's set separately.
    func liveFigure(_ style: Font.TextStyle) -> some View {
        font(.system(style)).fontWeight(.bold).fontWidth(.expanded).monospacedDigit()
    }
}
