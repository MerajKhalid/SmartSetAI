import SwiftUI

/// Beebo, moving according to his mood.
struct BeeboView: View {
    let mood: BeeboMood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(BeeboSchedule(mood: mood, isStill: reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            BeeboFigure(
                pose: pose(at: timeline.date),
                mouth: mood == .talking ? mouth(at: time) : nil,
                bubbles: mood == .thinking ? bubbles(at: time) : 0
            )
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.45), value: mood)
        .accessibilityHidden(true)
    }

    private func pose(at date: Date) -> BeeboPose {
        var pose = BeeboPose.of(mood)
        guard !reduceMotion else { return pose }
        let time = date.timeIntervalSinceReferenceDate
        switch mood {
        case .thinking:
            pose.headTilt += 3 * sin(time * 2)
        case .talking:
            pose.rightHand.x += 6 * sin(time * 5)
            pose.rightHand.y += 4 * cos(time * 5)
            pose.headTilt += 2 * sin(time * 3)
        case .hello, .listening, .proud, .asleep:
            break
        }
        if mood != .asleep, BeeboSchedule.isBlinking(at: date) { pose.eyeOpenness = 0.1 }
        return pose
    }

    /// Uneven, as real talking is.
    private func mouth(at time: Double) -> CGFloat {
        reduceMotion ? 0.5 : abs(sin(time * 9) * cos(time * 3.5))
    }

    /// One after the other, then again.
    private func bubbles(at time: Double) -> Int {
        reduceMotion ? 3 : Int(time * 2.5) % 4
    }
}
