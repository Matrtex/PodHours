import CoreMotion
import SwiftUI

/// 极光和常规主题共用一套渐变与动画，避免同一屏幕叠加两套全屏重绘。
struct AmbientGlassBackdrop: View {
    var aurora = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var visible = false

    var body: some View {
        let isDark = colorScheme == .dark
        let accent = ListeningTheme.accent
        let highlight = ListeningTheme.highlight
        let topColors = aurora
            ? [accent.opacity(0.40), highlight.opacity(0.23), .clear]
            : [accent.opacity(isDark ? 0.21 : 0.14), .clear]
        let bottomGlow = aurora ? accent.opacity(0.25) : highlight.opacity(isDark ? 0.15 : 0.09)
        let paused = reduceMotion || lowPower || !visible || scenePhase != .active
        TimelineView(.animation(minimumInterval: 0.1, paused: paused)) { context in
            let phase = paused ? 0 : context.date.timeIntervalSinceReferenceDate
            ZStack {
                RadialGradient(
                    colors: topColors,
                    center: UnitPoint(x: 0.80 + 0.11 * sin(phase / 7), y: 0.08 + 0.05 * cos(phase / 9)),
                    startRadius: 12,
                    endRadius: 460
                )
                RadialGradient(
                    colors: [bottomGlow, .clear],
                    center: UnitPoint(x: 0.17 + 0.08 * cos(phase / 8), y: 0.85 + 0.05 * sin(phase / 10)),
                    startRadius: 12,
                    endRadius: 410
                )
            }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private final class WinterTilt: ObservableObject {
    // 由飘雪时钟取样，传感器本身无需发布两次 SwiftUI 更新。
    private(set) var offset = CGPoint.zero
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 24.0
        // 倾斜仅用于雪晶与霜面微珠的实时流体视差，不记录或上传传感器数据。
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity, let self, self.manager.isDeviceMotionActive else { return }
            let vertical = max(-0.6, min(0.6, gravity.y + 0.5))
            offset = CGPoint(x: offset.x * 0.8 + gravity.x * 0.2, y: offset.y * 0.8 + vertical * 0.2)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        offset = .zero
    }
}

/// 苹果液态玻璃风格冬日雪景：复用跨平台雪晶粒子与流体雪球画布，并叠加 iPhone 倾斜视差。
struct WinterBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(WinterPreferences.tiltKey) private var winterTilt = true
    @StateObject private var tilt = WinterTilt()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var visible = false

    var body: some View {
        let paused = lowPower || !visible
        let tiltEnabled = !paused && winterTilt && !reduceMotion && scenePhase == .active
        WinterSnowfallCanvas(readTilt: { tiltEnabled ? tilt.offset : .zero }, paused: paused)
            .onAppear { visible = true }
            .onDisappear {
                visible = false
                tilt.stop()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
            .task(id: tiltEnabled) {
                if tiltEnabled { tilt.start() } else { tilt.stop() }
            }
    }
}
