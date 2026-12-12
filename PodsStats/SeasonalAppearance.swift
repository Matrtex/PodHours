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

/// 苹果液态玻璃风格冬日雪景：多景深柔焦雪晶、顶部冰霜辉光与流体折射微珠。
struct WinterBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("preferences.winterTilt") private var winterTilt = true
    @StateObject private var tilt = WinterTilt()

    private var tiltEnabled: Bool { winterTilt && !reduceMotion && scenePhase == .active }

    var body: some View {
        let isDark = colorScheme == .dark
        let frostHighlight = isDark
            ? Color(red: 0.72, green: 0.90, blue: 1.0)
            : Color(red: 0.44, green: 0.72, blue: 0.96)
        let crystalCore = isDark ? Color.white : Color(red: 0.96, green: 0.99, blue: 1.0)
        let crystalTint = isDark
            ? Color(red: 0.78, green: 0.94, blue: 1.0)
            : Color(red: 0.36, green: 0.64, blue: 0.90)

        ZStack {
            // 顶部极地冷霜晕彩，建立清冽通透的冬日空气感
            LinearGradient(
                colors: [
                    frostHighlight.opacity(isDark ? 0.18 : 0.14),
                    frostHighlight.opacity(isDark ? 0.06 : 0.04),
                    .clear
                ],
                startPoint: .top,
                endPoint: .center
            )

            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion || scenePhase != .active)) { context in
                let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                Canvas { graphics, size in
                    guard size.width > 0, size.height > 0 else { return }

                    // 三层景深雪晶粒子（远景细雪、中景柔雪、近景 Bokeh 光斑）
                    for index in 0..<42 {
                        let layer = index % 3
                        let seed = Double(index) * 1.37
                        let depthFactor = layer == 0 ? 0.45 : (layer == 1 ? 0.85 : 1.35)
                        let baseX = size.width * (Double((index * 139 + 29) % 499) / 499.0)
                        let sway = (8.0 * depthFactor) * sin(phase * (0.45 + Double(index % 4) * 0.12) + seed)
                        let wind = tilt.horizontal * size.width * 0.16 * depthFactor
                        let x = (baseX + sway + wind + size.width * 2).truncatingRemainder(dividingBy: size.width + 24) - 12

                        let speed = (10.0 + Double((index * 7) % 11)) * depthFactor
                        let y = (Double(index * 173) + phase * speed).truncatingRemainder(dividingBy: size.height + 36) - 18

                        let radius: CGFloat = layer == 0 ? 1.8 : (layer == 1 ? 3.2 : 6.2)
                        let twinkle = 0.76 + 0.24 * sin(phase * 1.4 + seed * 2.1)
                        let alpha = (layer == 0 ? 0.28 : (layer == 1 ? 0.42 : 0.24)) * twinkle

                        let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                        if layer == 2 {
                            // 近景 Bokeh 冰晶光斑：中心柔亮、边缘渐隐羽化，偶发星芒闪烁
                            let gradient = Gradient(colors: [
                                crystalCore.opacity(alpha * 1.15),
                                crystalTint.opacity(alpha * 0.55),
                                .clear
                            ])
                            graphics.fill(
                                Path(ellipseIn: rect),
                                with: .radialGradient(gradient, center: CGPoint(x: x, y: y), startRadius: 0, endRadius: radius)
                            )
                            if index % 5 == 0 && twinkle > 0.88 {
                                var star = Path()
                                let arm = radius * 1.15
                                star.move(to: CGPoint(x: x - arm, y: y))
                                star.addLine(to: CGPoint(x: x + arm, y: y))
                                star.move(to: CGPoint(x: x, y: y - arm))
                                star.addLine(to: CGPoint(x: x, y: y + arm))
                                graphics.stroke(star, with: .color(crystalCore.opacity(alpha * 0.8)), lineWidth: 0.8)
                            }
                        } else {
                            let color = (index % 2 == 0 ? crystalCore : crystalTint).opacity(alpha)
                            graphics.fill(Path(ellipseIn: rect), with: .color(color))
                        }
                    }

                    // 底部柔和霜丘流线（取代生硬物体图标，营造极简静谧冬日质感）
                    let horizonY = size.height - 86
                    var drift = Path()
                    drift.move(to: CGPoint(x: 0, y: size.height))
                    drift.addLine(to: CGPoint(x: 0, y: horizonY + 14))
                    drift.addCurve(
                        to: CGPoint(x: size.width, y: horizonY + 6),
                        control1: CGPoint(x: size.width * 0.32 + tilt.horizontal * 24, y: horizonY - 18),
                        control2: CGPoint(x: size.width * 0.68 + tilt.horizontal * 24, y: horizonY + 30)
                    )
                    drift.addLine(to: CGPoint(x: size.width, y: size.height))
                    drift.closeSubpath()

                    graphics.fill(
                        drift,
                        with: .linearGradient(
                            Gradient(colors: [
                                crystalCore.opacity(isDark ? 0.09 : 0.36),
                                crystalTint.opacity(isDark ? 0.03 : 0.12),
                                .clear
                            ]),
                            startPoint: CGPoint(x: size.width * 0.5, y: horizonY - 12),
                            endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                        )
                    )

                    // 霜丘顶部高光冰线
                    var ridge = Path()
                    ridge.move(to: CGPoint(x: 0, y: horizonY + 14))
                    ridge.addCurve(
                        to: CGPoint(x: size.width, y: horizonY + 6),
                        control1: CGPoint(x: size.width * 0.32 + tilt.horizontal * 24, y: horizonY - 18),
                        control2: CGPoint(x: size.width * 0.68 + tilt.horizontal * 24, y: horizonY + 30)
                    )
                    graphics.stroke(
                        ridge,
                        with: .linearGradient(
                            Gradient(colors: [.clear, crystalCore.opacity(isDark ? 0.28 : 0.65), .clear]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: size.width, y: 0)
                        ),
                        lineWidth: 1.0
                    )

                    // 液态玻璃雪球微珠：随设备倾斜轻盈滚动的立体折射珠光球
                    let orbSpecs: [(base: Double, radius: CGFloat, lift: CGFloat)] = [
                        (0.18, 6.5, 4),
                        (0.39, 9.0, -3),
                        (0.64, 5.5, 6),
                        (0.83, 8.0, -1)
                    ]
                    for (idx, orb) in orbSpecs.enumerated() {
                        let driftOffset = tilt.horizontal * Double(18 + idx * 8)
                        let floatY = CGFloat(sin(phase * 1.1 + Double(idx) * 1.7) * 2.6)
                        let cx = size.width * orb.base + CGFloat(driftOffset)
                        let cy = horizonY + 14 + orb.lift + floatY + CGFloat(tilt.vertical * 6)
                        let orbRect = CGRect(x: cx - orb.radius, y: cy - orb.radius,
                                             width: orb.radius * 2, height: orb.radius * 2)

                        // 球体通透渐变底面
                        graphics.fill(
                            Path(ellipseIn: orbRect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    crystalCore.opacity(isDark ? 0.38 : 0.62),
                                    crystalTint.opacity(isDark ? 0.16 : 0.26),
                                    crystalTint.opacity(isDark ? 0.05 : 0.08)
                                ]),
                                center: CGPoint(x: cx - orb.radius * 0.3, y: cy - orb.radius * 0.3),
                                startRadius: 1,
                                endRadius: orb.radius
                            )
                        )
                        // 球面镜面高光环描边
                        graphics.stroke(
                            Path(ellipseIn: orbRect),
                            with: .linearGradient(
                                Gradient(colors: [
                                    crystalCore.opacity(isDark ? 0.55 : 0.85),
                                    crystalTint.opacity(isDark ? 0.14 : 0.25)
                                ]),
                                startPoint: CGPoint(x: orbRect.minX, y: orbRect.minY),
                                endPoint: CGPoint(x: orbRect.maxX, y: orbRect.maxY)
                            ),
                            lineWidth: 0.9
                        )
                    }
                }
            }
        }
        .task(id: tiltEnabled) {
            if tiltEnabled { tilt.start() } else { tilt.stop() }
        }
        .onDisappear { tilt.stop() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
