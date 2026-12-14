// 报告音频标识与分贝分级徽章组件。

import SwiftUI

struct ReportAudioMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @ObservedObject private var diagnostics = DiagnosticsLogger.shared

    var body: some View {
        let paused = reduceMotion || minimalEffects || scenePhase != .active || diagnostics.shouldPauseDecorativeMotion
        TimelineView(.animation(minimumInterval: 0.2, paused: paused)) { context in
            let phase = paused ? 0 : context.date.timeIntervalSinceReferenceDate * 2.0
            ZStack {
                Image(systemName: "music.note")
                    .font(.system(size: 21, weight: .medium))
                    .offset(x: -4, y: paused ? 0 : CGFloat(sin(phase)) * 2 + 2)
                Image(systemName: "music.note")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(0.55)
                    .offset(x: 10, y: paused ? -8 : CGFloat(sin(phase + 1.6)) * 2 - 9)
            }
        }
        .foregroundStyle(ListeningTheme.accent)
        .frame(width: 46, height: 46)
        .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }
}
