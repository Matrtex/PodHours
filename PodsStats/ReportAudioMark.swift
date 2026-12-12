import SwiftUI

struct ReportAudioMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1, paused: reduceMotion || scenePhase != .active)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate * 2.2
            ZStack {
                Image(systemName: "music.note")
                    .font(.system(size: 21, weight: .medium))
                    .offset(x: -4, y: CGFloat(sin(phase)) * 2 + 2)
                Image(systemName: "music.note")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(0.55)
                    .offset(x: 10, y: CGFloat(sin(phase + 1.6)) * 2 - 9)
            }
        }
        .foregroundStyle(ListeningTheme.accent)
        .frame(width: 46, height: 46)
        .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }
}
