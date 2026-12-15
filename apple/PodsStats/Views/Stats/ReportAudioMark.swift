// 报告音频标识与分贝分级徽章组件。

import SwiftUI

struct ReportAudioMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @ObservedObject private var diagnostics = DiagnosticsLogger.shared

    var body: some View {
        let isPad = horizontalSize == .regular
        let boxSize: CGFloat = isPad ? 54 : 46
        let paused = reduceMotion || minimalEffects || scenePhase != .active || diagnostics.shouldPauseDecorativeMotion
        TimelineView(.animation(minimumInterval: 0.2, paused: paused)) { context in
            let phase = paused ? 0 : context.date.timeIntervalSinceReferenceDate * 2.0
            ZStack {
                Image(systemName: "music.note")
                    .font(.system(size: isPad ? 25 : 21, weight: .medium))
                    .offset(x: isPad ? -5 : -4, y: paused ? 0 : CGFloat(sin(phase)) * 2 + 2)
                Image(systemName: "music.note")
                    .font(.system(size: isPad ? 13 : 11, weight: .semibold))
                    .opacity(0.55)
                    .offset(x: isPad ? 12 : 10, y: paused ? (isPad ? -9 : -8) : CGFloat(sin(phase + 1.6)) * 2 - (isPad ? 10 : 9))
            }
        }
        .foregroundStyle(ListeningTheme.accent)
        .frame(width: boxSize, height: boxSize)
        .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: isPad ? 14 : 12))
        .accessibilityHidden(true)
    }
}
