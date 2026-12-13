import CoreMotion
import SwiftUI

/// 极光和常规主题共用一套静态高光栅渐变背景，避免全屏高频重绘导致底层半透明玻璃不断重算模糊而发热。
struct AmbientGlassBackdrop: View {
    var aurora = false
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true

    var body: some View {
        let _ = autoHoliday
        let effective = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
        let isDark = colorScheme == .dark
        let isFest = effective.isFestival
        let isChristmas = effective == .christmas
        let accent = ListeningTheme.accent
        let highlight = ListeningTheme.highlight
        let festGlow = effective.festivalSecondaryGlow
        let topColors = isFest
            ? [festGlow.opacity(0.28), accent.opacity(0.18), .clear]
            : (aurora
                ? [accent.opacity(isDark ? 0.36 : 0.24), highlight.opacity(isDark ? 0.22 : 0.14), .clear]
                : [accent.opacity(isDark ? 0.18 : 0.12), .clear])
        let bottomGlow = isChristmas
            ? Color(hex: 0x1aa85c).opacity(0.24)
            : (isFest
                ? festGlow.opacity(0.22)
                : (aurora ? highlight.opacity(isDark ? 0.22 : 0.14) : highlight.opacity(isDark ? 0.12 : 0.08)))

        ZStack {
            RadialGradient(
                colors: topColors,
                center: UnitPoint(x: 0.82, y: 0.10),
                startRadius: 12,
                endRadius: 460
            )
            RadialGradient(
                colors: [bottomGlow, .clear],
                center: UnitPoint(x: 0.18, y: 0.85),
                startRadius: 12,
                endRadius: 410
            )
            if isFest {
                RadialGradient(
                    colors: [accent.opacity(0.18), .clear],
                    center: UnitPoint(x: 0.50, y: 0.18),
                    startRadius: 10,
                    endRadius: 340
                )
            }
        }
        .drawingGroup()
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
        manager.deviceMotionUpdateInterval = 1.0 / 12.0
        // 倾斜仅用于雪晶与霜面微珠的实时流体视差，不记录或上传传感器数据。
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity, let self, self.manager.isDeviceMotionActive else { return }
            let vertical = max(-0.6, min(0.6, gravity.y + 0.5))
            offset = CGPoint(x: offset.x * 0.82 + gravity.x * 0.18, y: offset.y * 0.82 + vertical * 0.18)
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        offset = .zero
    }
}

/// 苹果液态玻璃风格冬日雪景：使用低功耗节能帧率、温控降频与可选倾斜视差，防止 iPhone 发热。
struct WinterBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(WinterPreferences.tiltKey) private var winterTilt = true
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @StateObject private var tilt = WinterTilt()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var thermalState = ProcessInfo.processInfo.thermalState
    @State private var visible = false

    var body: some View {
        let thermalHot = thermalState == .serious || thermalState == .critical
        let paused = lowPower || thermalHot || minimalEffects || !visible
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
            .onReceive(NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
                thermalState = ProcessInfo.processInfo.thermalState
            }
            .task(id: tiltEnabled) {
                if tiltEnabled { tilt.start() } else { tilt.stop() }
            }
    }
}
