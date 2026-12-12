import CoreMotion
import SwiftUI

/// 极光主题动态环境光景，提供克制柔滑的弥散光晕，衬托液态玻璃透光层。
struct AuroraBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.10, paused: reduceMotion)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            let primaryOpacity = colorScheme == .dark ? 0.36 : 0.22
            let secondaryOpacity = colorScheme == .dark ? 0.24 : 0.14
            ZStack {
                RadialGradient(
                    colors: [ListeningTheme.mint.opacity(primaryOpacity),
                             ListeningTheme.blue.opacity(secondaryOpacity),
                             .clear],
                    center: UnitPoint(x: 0.78 + 0.14 * sin(phase / 8), y: 0.10 + 0.05 * cos(phase / 11)),
                    startRadius: 20,
                    endRadius: 480
                )
                RadialGradient(
                    colors: [ListeningTheme.accent.opacity(secondaryOpacity), .clear],
                    center: UnitPoint(x: 0.15 + 0.10 * cos(phase / 10), y: 0.84),
                    startRadius: 16,
                    endRadius: 400
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 所有主题共用的慢呼吸氛围光层，为液态玻璃容器提供流动折射基底。
struct AmbientGlassBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var drift = false

    var body: some View {
        let isDark = colorScheme == .dark
        let topGlow = ListeningTheme.accent.opacity(isDark ? 0.21 : 0.14)
        let bottomGlow = ListeningTheme.blue.opacity(isDark ? 0.15 : 0.09)
        let shouldAnimate = !reduceMotion && scenePhase == .active
        ZStack {
            RadialGradient(
                colors: [topGlow, .clear],
                center: UnitPoint(x: drift ? 0.72 : 0.88, y: drift ? 0.12 : 0.04),
                startRadius: 12,
                endRadius: 460
            )
            RadialGradient(
                colors: [bottomGlow, .clear],
                center: UnitPoint(x: drift ? 0.24 : 0.10, y: drift ? 0.80 : 0.90),
                startRadius: 12,
                endRadius: 410
            )
        }
        .onAppear {
            guard shouldAnimate else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
        .onChange(of: shouldAnimate) { active in
            if active {
                withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                    drift = true
                }
            } else {
                drift = false
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private final class WinterTilt: ObservableObject {
    @Published private(set) var horizontal = 0.0
    @Published private(set) var vertical = 0.0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        // 倾斜仅用于雪晶与霜面微珠的实时流体视差，不记录或上传传感器数据。
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity, let self else { return }
            horizontal = horizontal * 0.82 + gravity.x * 0.18
            vertical = vertical * 0.82 + max(-0.6, min(0.6, gravity.y + 0.5)) * 0.18
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        horizontal = 0
        vertical = 0
    }
}

/// 苹果液态玻璃风格冬日雪景：复用跨平台雪晶粒子与流体雪球画布，并叠加 iPhone 倾斜视差。
struct WinterBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(WinterPreferences.tiltKey) private var winterTilt = true
    @StateObject private var tilt = WinterTilt()

    private var tiltEnabled: Bool { winterTilt && !reduceMotion && scenePhase == .active }

    var body: some View {
        WinterSnowfallCanvas(
            horizontalTilt: tiltEnabled ? tilt.horizontal : 0,
            verticalTilt: tiltEnabled ? tilt.vertical : 0,
            horizonBottomOffset: 86
        )
        .task(id: tiltEnabled) {
            if tiltEnabled { tilt.start() } else { tilt.stop() }
        }
        .onDisappear { tilt.stop() }
    }
}
