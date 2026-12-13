import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// 冬季三大独立效果的存储键与历史开关迁移。
enum WinterPreferences {
    static let defaultEnabled = true
    static let snowfallKey = "preferences.winterSnowfall"
    static let frostKey = "preferences.winterFrost"
    static let snowCapKey = "preferences.winterSnowCap"
    static let tiltKey = "preferences.winterTilt"
    static let legacySceneKey = "preferences.winterScene"

    static func migrateIfNeeded() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: snowfallKey) == nil,
           defaults.object(forKey: legacySceneKey) != nil {
            let enabled = defaults.bool(forKey: legacySceneKey)
            defaults.set(enabled, forKey: snowfallKey)
            defaults.set(enabled, forKey: frostKey)
            defaults.set(enabled, forKey: snowCapKey)
        }
    }
}

// （多套配色枚举与可搜索主题/语言选择器已拆分封装至 Shared/ThemePalettes.swift）

/// 卡片及输入框边缘结冰霜花覆盖层（右上与左上放射结晶分支 + 细碎冻雾粒子）。
struct WinterFrostOverlay: View {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        let frostFog = isDark ? Color(red: 0.92, green: 0.96, blue: 1.0) : Color(red: 0.45, green: 0.72, blue: 0.96)
        let crystalTint = isDark ? Color(red: 0.95, green: 0.98, blue: 1.0) : Color(red: 0.65, green: 0.85, blue: 0.99)
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        Canvas { graphics, size in
            guard size.width > 12, size.height > 12 else { return }
            let w = size.width
            let h = size.height

            // 仅在右上角与左下角呈现非均匀斜向磨砂寒雾，右下角与左上角保持通透
            graphics.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .radialGradient(
                    Gradient(colors: [frostFog.opacity(isDark ? 0.18 : 0.20), frostFog.opacity(0.05), .clear]),
                    center: CGPoint(x: w, y: 0),
                    startRadius: 1,
                    endRadius: min(w * 0.36, 108)
                )
            )
            graphics.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .radialGradient(
                    Gradient(colors: [frostFog.opacity(isDark ? 0.14 : 0.16), frostFog.opacity(0.04), .clear]),
                    center: CGPoint(x: 0, y: h),
                    startRadius: 1,
                    endRadius: min(w * 0.24, 72)
                )
            )

            func hash(_ seed: Int) -> CGFloat {
                var x = UInt32(bitPattern: Int32(truncatingIfNeeded: seed)) &* 747796405 &+ 2891336453
                x = ((x >> ((x >> 28) &+ 4)) ^ x) &* 277803737
                x = (x >> 22) ^ x
                return CGFloat(x & 0xFFFF) / 65535.0
            }

            func addIceNeedle(_ path: inout Path, origin: CGPoint, angle: CGFloat, length: CGFloat, seedOffset: Int) {
                let end = CGPoint(
                    x: max(0.5, min(w - 0.5, origin.x + cos(angle) * length)),
                    y: max(0.5, min(h - 0.5, origin.y + sin(angle) * length))
                )
                path.move(to: origin)
                path.addLine(to: end)
                let spurCount = 2 + Int(hash(seedOffset) * 2.5)
                for k in 0..<spurCount {
                    let t = min(0.86, max(0.18, 0.24 + CGFloat(k) * 0.24 + (hash(seedOffset + k + 1) - 0.5) * 0.1))
                    let bx = origin.x + (end.x - origin.x) * t
                    let by = origin.y + (end.y - origin.y) * t
                    for side in [-1.0, 1.0] {
                        if hash(seedOffset + k * 7 + (side > 0 ? 3 : 9)) < 0.68 {
                            let sang = angle + CGFloat(side) * (0.64 + hash(seedOffset + k) * 0.30)
                            let slen = length * (0.20 + hash(seedOffset + k + 5) * 0.16)
                            path.move(to: CGPoint(x: bx, y: by))
                            path.addLine(to: CGPoint(
                                x: max(0.5, min(w - 0.5, bx + cos(sang) * slen)),
                                y: max(0.5, min(h - 0.5, by + sin(sang) * slen))
                            ))
                        }
                    }
                }
            }

            var trCracks = Path()
            // 沿顶部右半缘斜向下刺入的刚直冰针
            let topStart = w * 0.58
            for i in 0..<10 {
                let t = CGFloat(i) / 9.0
                let x0 = topStart + (w - topStart - 4) * t
                let ang = CGFloat.pi * (0.56 + hash(20 + i) * 0.22)
                let len = (7 + t * 18) * (0.8 + hash(30 + i) * 0.4)
                addIceNeedle(&trCracks, origin: CGPoint(x: x0, y: 0.5), angle: ang, length: len, seedOffset: 100 + i * 13)
            }
            // 右上拐角密集交错叠织冰裂
            for i in 0..<10 {
                let onTop = i % 2 == 0
                let x0 = onTop ? (w - 2 - hash(200 + i) * 28) : (w - 0.5)
                let y0 = onTop ? 0.5 : (2 + hash(220 + i) * min(32, h * 0.45))
                let ang = CGFloat.pi * (onTop ? (0.62 + hash(240 + i) * 0.30) : (0.78 + hash(260 + i) * 0.34))
                let len = 12 + hash(280 + i) * 20
                addIceNeedle(&trCracks, origin: CGPoint(x: x0, y: y0), angle: ang, length: len, seedOffset: 300 + i * 17)
            }
            // 沿右缘向下渐稀的短冰针
            for i in 0..<5 {
                let t = 1.0 - CGFloat(i) / 5.0
                let y0 = min(h - 4, 24 + CGFloat(i) * (h * 0.14))
                let ang = CGFloat.pi * (0.88 + hash(390 + i) * 0.24)
                addIceNeedle(&trCracks, origin: CGPoint(x: w - 0.5, y: y0), angle: ang, length: 7 + t * 12, seedOffset: 400 + i * 11)
            }

            graphics.stroke(
                trCracks,
                with: .radialGradient(
                    Gradient(colors: [crystalTint.opacity(isDark ? 0.44 : 0.58), .clear]),
                    center: CGPoint(x: w, y: 0),
                    startRadius: 2,
                    endRadius: min(w * 0.36, 98)
                ),
                style: StrokeStyle(lineWidth: 0.52, lineCap: .butt)
            )

            // 左下角扇区刚直交错冰裂纹
            var blCracks = Path()
            let blSeeds: [(CGPoint, CGFloat, CGFloat)] = [
                (CGPoint(x: 1, y: h - 1), -.pi * 0.20, 26),
                (CGPoint(x: 8, y: h - 0.5), -.pi * 0.31, 22),
                (CGPoint(x: 0.5, y: h - 8), -.pi * 0.10, 22),
                (CGPoint(x: 16, y: h - 0.5), -.pi * 0.38, 15),
                (CGPoint(x: 0.5, y: max(h * 0.72, h - 18)), -.pi * 0.04, 15)
            ]
            for (idx, item) in blSeeds.enumerated() {
                addIceNeedle(&blCracks, origin: item.0, angle: item.1, length: item.2, seedOffset: 500 + idx * 19)
            }
            blCracks.move(to: CGPoint(x: 1, y: max(h * 0.7, h - 14)))
            blCracks.addLine(to: CGPoint(x: 20, y: h - 2))
            blCracks.move(to: CGPoint(x: 6, y: h - 0.5))
            blCracks.addLine(to: CGPoint(x: 18, y: max(h * 0.65, h - 16)))

            graphics.stroke(
                blCracks,
                with: .radialGradient(
                    Gradient(colors: [crystalTint.opacity(isDark ? 0.36 : 0.48), .clear]),
                    center: CGPoint(x: 0, y: h),
                    startRadius: 2,
                    endRadius: min(w * 0.24, 60)
                ),
                style: StrokeStyle(lineWidth: 0.48, lineCap: .butt)
            )

            // 细碎微方点冰晶雪尘（合并成单一 Path 批提交以大幅降低 GPU 光栅化开销）
            let trRadius = min(w * 0.32, 94)
            let blRadius = min(w * 0.22, 62)
            var trDust = Path()
            for idx in 0..<56 {
                let theta = CGFloat.pi * (0.50 + hash(idx * 3 + 1) * 0.50)
                let dist = pow(hash(idx * 3 + 2), 2.0) * trRadius
                let x = w + cos(theta) * dist
                let y = sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                let s: CGFloat = 0.65 + hash(idx * 3 + 3) * 0.55
                trDust.addRect(CGRect(x: x, y: y, width: s, height: s))
            }
            graphics.fill(trDust, with: .color(crystalTint.opacity(isDark ? 0.36 : 0.46)))

            var blDust = Path()
            for idx in 120..<152 {
                let theta = -CGFloat.pi * (hash(idx * 3 + 1) * 0.50)
                let dist = pow(hash(idx * 3 + 2), 2.1) * blRadius
                let x = cos(theta) * dist
                let y = h + sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                let s: CGFloat = 0.60 + hash(idx * 3 + 3) * 0.50
                blDust.addRect(CGRect(x: x, y: y, width: s, height: s))
            }
            graphics.fill(blDust, with: .color(crystalTint.opacity(isDark ? 0.30 : 0.40)))
        }
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(
                LinearGradient(
                    colors: [
                        Color.white.opacity(isDark ? 0.30 : 0.78),
                        Color.white.opacity(isDark ? 0.10 : 0.34),
                        Color.white.opacity(isDark ? 0.24 : 0.68)
                    ],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                ),
                lineWidth: 0.9
            )
        }
        .drawingGroup()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 卡片顶部积雪造型变体：通过局部覆盖与断续曲线防止多张卡片千篇一律产生视觉疲劳。
enum WinterSnowCapVariant: Equatable {
    case plushMound
    case leftDrift
    case rightDrift
    case splitPatches
}

/// 贴合圆角容器顶部外侧沿线的差异化积雪丘（支持宽幅双峰、左偏融雪、右偏聚雪、断续双簇 4 种形态）。
struct WinterSnowCapOverlay: View {
    let cornerRadius: CGFloat
    var height: CGFloat = 8
    var variant: WinterSnowCapVariant = .plushMound
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("preferences.theme") private var themeRaw = "system"
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true

    private struct PatchSpan {
        let startFrac: CGFloat
        let endFrac: CGFloat
        let shape: (CGFloat) -> CGFloat
    }

    private var patches: [PatchSpan] {
        switch variant {
        case .plushMound:
            return [
                PatchSpan(startFrac: 0.0, endFrac: 1.0) { t in
                    let p1 = 0.34 * exp(-pow((t - 0.25) / 0.16, 2))
                    let p2 = 0.24 * exp(-pow((t - 0.78) / 0.17, 2))
                    let dip = -0.14 * exp(-pow((t - 0.54) / 0.10, 2))
                    return 0.48 + p1 + p2 + dip + 0.08 * sin(t * .pi * 7.0)
                }
            ]
        case .leftDrift:
            return [
                PatchSpan(startFrac: 0.0, endFrac: 0.62) { t in
                    let p1 = 0.40 * exp(-pow((t - 0.30) / 0.24, 2))
                    return 0.44 + p1 + 0.14 * sin(t * .pi * 4.5 + 0.4)
                }
            ]
        case .rightDrift:
            return [
                PatchSpan(startFrac: 0.40, endFrac: 1.0) { t in
                    let p1 = 0.40 * exp(-pow((t - 0.68) / 0.22, 2))
                    return 0.44 + p1 + 0.12 * cos(t * .pi * 5.0)
                }
            ]
        case .splitPatches:
            return [
                PatchSpan(startFrac: 0.03, endFrac: 0.31) { t in
                    0.40 + 0.42 * sin(t * .pi)
                },
                PatchSpan(startFrac: 0.58, endFrac: 0.94) { t in
                    0.44 + 0.40 * exp(-pow((t - 0.55) / 0.28, 2)) + 0.10 * cos(t * .pi * 3.5)
                }
            ]
        }
    }

    var body: some View {
        let _ = autoHoliday
        let effective = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
        let isDark = colorScheme == .dark
        let isChristmas = effective == .christmas
        if effective.isWintry {
        GeometryReader { geo in
            let w = geo.size.width
            if w > 24 {
                let inset = min(cornerRadius * 0.5, 11)
                let snowTop = isChristmas
                    ? Color(red: 1.0, green: 0.985, blue: 0.95)
                    : (isDark ? Color(red: 0.96, green: 0.98, blue: 1.0) : Color(red: 0.985, green: 0.995, blue: 1.0))
                let snowMid = Color(red: 0.86, green: 0.93, blue: 0.99)
                let snowBase = Color(red: 0.68, green: 0.83, blue: 0.97)

                Canvas { graphics, size in
                    let usable = size.width - inset * 2
                    guard usable > 16 else { return }
                    let h = size.height

                    for patch in patches {
                        let px0 = inset + usable * patch.startFrac
                        let px1 = inset + usable * patch.endFrac
                        let span = px1 - px0
                        guard span > 10 else { continue }
                        let segs = max(14, Int(span / 12))
                        var pts: [CGPoint] = []
                        for i in 0...segs {
                            let t = CGFloat(i) / CGFloat(segs)
                            let x = px0 + span * t
                            let fade = pow(sin(CGFloat.pi * t), CGFloat(0.72))
                            let drift = fade * max(0.08, min(0.95, patch.shape(t)))
                            pts.append(CGPoint(x: x, y: h * (1.0 - drift)))
                        }

                        var ridge = Path()
                        ridge.move(to: CGPoint(x: px0, y: h))
                        ridge.addQuadCurve(to: pts[0], control: CGPoint(x: px0 + 2, y: h))
                        for i in 1..<pts.count {
                            let prev = pts[i - 1]
                            let cur = pts[i]
                            let mid = CGPoint(x: (prev.x + cur.x) * 0.5, y: (prev.y + cur.y) * 0.5)
                            ridge.addQuadCurve(to: mid, control: prev)
                        }
                        ridge.addLine(to: pts.last ?? CGPoint(x: px1, y: h))
                        ridge.addQuadCurve(to: CGPoint(x: px1, y: h),
                                           control: CGPoint(x: px1 - 2, y: h))

                        var cap = ridge
                        cap.closeSubpath()

                        graphics.fill(
                            cap,
                            with: .linearGradient(
                                Gradient(colors: [
                                    snowTop.opacity(0.96),
                                    snowMid.opacity(isDark ? 0.90 : 0.95),
                                    snowBase.opacity(isDark ? 0.76 : 0.84)
                                ]),
                                startPoint: CGPoint(x: size.width * 0.5, y: 0),
                                endPoint: CGPoint(x: size.width * 0.5, y: h)
                            )
                        )
                        graphics.stroke(ridge, with: .color(.white.opacity(0.85)), lineWidth: 0.7)
                    }
                }
                .frame(height: height)
                .drawingGroup()
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        }
    }
}

/// 立体多层雪覆冷杉圣诞树（含挂饰彩灯、树顶伯利恒金星与圣诞礼盒，可点击交互切换闪烁状态）。
struct ChristmasTreeOrnamentView: View {
    var height: CGFloat = 92
    var showGifts: Bool = true
    var animated: Bool = true
    var interactive: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @State private var lightsTwinkle = true
    @State private var bounceScale: CGFloat = 1.0

    var body: some View {
        let canAnimate = animated && lightsTwinkle && !minimalEffects && !reduceMotion
        let canvas = Group {
            if canAnimate {
                TimelineView(.animation(minimumInterval: 0.45, paused: false)) { context in
                    treeCanvas(phase: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                treeCanvas(phase: 0)
            }
        }
        let content = canvas
            .frame(width: height * 0.84, height: height)
            .scaleEffect(bounceScale)

        if interactive {
            Button {
                lightsTwinkle.toggle()
                #if os(iOS)
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                #endif
                withAnimation(.spring(response: 0.28, dampingFraction: 0.52)) { bounceScale = 1.12 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.68)) { bounceScale = 1.0 }
                }
            } label: {
                content
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("圣诞夜"))
            .accessibilityHint(L10n.text("点击切换圣诞树彩灯"))
        } else {
            content.accessibilityHidden(true)
        }
    }

    private func treeCanvas(phase: TimeInterval) -> some View {
        Canvas { graphics, size in
            let w = size.width
            let h = size.height
            let cx = w * 0.5

            // 底层暖金与松绿柔和微光
            let aura = Path(ellipseIn: CGRect(x: cx - w * 0.44, y: h * 0.18, width: w * 0.88, height: h * 0.72))
            graphics.fill(aura, with: .radialGradient(
                Gradient(colors: [Color(red: 0.96, green: 0.78, blue: 0.36).opacity(0.22),
                                  Color(red: 0.85, green: 0.15, blue: 0.22).opacity(0.10), .clear]),
                center: CGPoint(x: cx, y: h * 0.56),
                startRadius: 2,
                endRadius: w * 0.48
            ))

            // 树干
            let trunkW = w * 0.13
            let trunkH = h * (showGifts ? 0.14 : 0.16)
            let trunkY = h * (showGifts ? 0.82 : 0.83)
            graphics.fill(
                Path(roundedRect: CGRect(x: cx - trunkW * 0.5, y: trunkY, width: trunkW, height: trunkH), cornerRadius: 2),
                with: .color(Color(red: 0.42, green: 0.24, blue: 0.15))
            )

            // 四层渐变松针树冠与雪霜描边
            let tiers: [(top: CGFloat, bot: CGFloat, hw: CGFloat, topColor: Color, botColor: Color)] = [
                (0.16, 0.34, 0.19, Color(red: 0.14, green: 0.56, blue: 0.35), Color(red: 0.06, green: 0.29, blue: 0.18)),
                (0.28, 0.51, 0.29, Color(red: 0.12, green: 0.50, blue: 0.31), Color(red: 0.05, green: 0.25, blue: 0.15)),
                (0.42, 0.68, 0.38, Color(red: 0.10, green: 0.45, blue: 0.28), Color(red: 0.04, green: 0.21, blue: 0.13)),
                (0.56, 0.84, 0.46, Color(red: 0.08, green: 0.40, blue: 0.25), Color(red: 0.03, green: 0.17, blue: 0.10)),
            ]
            for tier in tiers {
                var p = Path()
                p.move(to: CGPoint(x: cx, y: h * tier.top))
                p.addLine(to: CGPoint(x: cx + w * tier.hw, y: h * tier.bot))
                p.addQuadCurve(
                    to: CGPoint(x: cx - w * tier.hw, y: h * tier.bot),
                    control: CGPoint(x: cx, y: h * (tier.bot + 0.04))
                )
                p.closeSubpath()
                graphics.fill(p, with: .linearGradient(
                    Gradient(colors: [tier.topColor, tier.botColor]),
                    startPoint: CGPoint(x: cx, y: h * tier.top),
                    endPoint: CGPoint(x: cx, y: h * tier.bot)
                ))
                // 枝头微雪高光边
                var snow = Path()
                snow.move(to: CGPoint(x: cx - w * tier.hw * 0.92, y: h * (tier.bot - 0.005)))
                snow.addQuadCurve(
                    to: CGPoint(x: cx + w * tier.hw * 0.92, y: h * (tier.bot - 0.005)),
                    control: CGPoint(x: cx, y: h * (tier.bot + 0.04))
                )
                graphics.stroke(snow, with: .color(Color.white.opacity(0.65)), lineWidth: max(1.0, height * 0.015))
            }

            // 缠绕金色灯带与彩灯球
            let bulbs: [(CGFloat, CGFloat, Color, Double)] = [
                (0.50, 0.27, Color(red: 0.90, green: 0.20, blue: 0.26), 0.0),
                (0.42, 0.43, Color(red: 0.98, green: 0.82, blue: 0.40), 0.8),
                (0.59, 0.44, Color(red: 0.48, green: 0.91, blue: 0.82), 1.6),
                (0.35, 0.60, Color(red: 0.90, green: 0.20, blue: 0.26), 1.2),
                (0.51, 0.59, Color(red: 0.98, green: 0.82, blue: 0.40), 2.1),
                (0.66, 0.61, Color(red: 0.96, green: 0.55, blue: 0.62), 0.4),
                (0.28, 0.77, Color(red: 0.98, green: 0.82, blue: 0.40), 1.7),
                (0.45, 0.78, Color(red: 0.48, green: 0.91, blue: 0.82), 0.6),
                (0.60, 0.76, Color(red: 0.90, green: 0.20, blue: 0.26), 2.4),
                (0.73, 0.78, Color(red: 0.98, green: 0.82, blue: 0.40), 1.0),
            ]
            let rBulb = max(2.2, height * 0.030)
            for b in bulbs {
                let glow = 0.55 + 0.45 * sin(phase * 2.4 + b.3)
                let pt = CGPoint(x: w * b.0, y: h * b.1)
                graphics.fill(
                    Path(ellipseIn: CGRect(x: pt.x - rBulb, y: pt.y - rBulb, width: rBulb * 2, height: rBulb * 2)),
                    with: .color(b.2.opacity(lightsTwinkle ? glow : 0.95))
                )
            }

            if showGifts {
                let g1 = CGRect(x: cx - w * 0.34, y: h * 0.86, width: w * 0.17, height: h * 0.12)
                graphics.fill(Path(roundedRect: g1, cornerRadius: 2), with: .color(Color(red: 0.76, green: 0.13, blue: 0.19)))
                graphics.fill(Path(CGRect(x: g1.midX - 1.2, y: g1.minY, width: 2.4, height: g1.height)), with: .color(Color(red: 0.97, green: 0.80, blue: 0.42)))
                let g2 = CGRect(x: cx + w * 0.14, y: h * 0.85, width: w * 0.19, height: h * 0.13)
                graphics.fill(Path(roundedRect: g2, cornerRadius: 2), with: .color(Color(red: 0.10, green: 0.44, blue: 0.29)))
                graphics.fill(Path(CGRect(x: g2.midX - 1.2, y: g2.minY, width: 2.4, height: g2.height)), with: .color(Color(red: 0.90, green: 0.22, blue: 0.28)))
            }

            // 树顶八角伯利恒金星
            let sy = h * 0.10
            let sr = max(5.5, height * 0.075)
            var star = Path()
            for i in 0..<8 {
                let ang = Double(i) * .pi / 4.0 - .pi / 2.0
                let rad = i % 2 == 0 ? sr : sr * 0.32
                let pt = CGPoint(x: cx + CGFloat(cos(ang)) * rad, y: sy + CGFloat(sin(ang)) * rad)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            graphics.fill(star, with: .color(Color(red: 1.0, green: 0.88, blue: 0.46)))
        }
    }
}

/// 全端通用节日特色装饰角标：圣诞夜呈现立体圣诞树，其余节日各自匹配独有象征徽标。
struct FestivalOrnamentView: View {
    let theme: ThemeChoice
    var height: CGFloat = 68
    @State private var pulseCount = 0

    private var festivalSymbol: String {
        switch theme {
        case .spring: return "flame.fill"
        case .lantern: return "sun.max.fill"
        case .newyear: return "fireworks"
        case .orthodox: return "sparkle"
        case .valentine: return "heart.fill"
        case .stpatrick: return "leaf.fill"
        case .sakurafest: return "camera.macro"
        case .easter: return "globe.americas.fill"
        case .musicday: return "music.note.list"
        case .duanwu: return "water.waves"
        case .midautumn: return "moon.stars.fill"
        case .halloween: return "moonphase.waning.gibbous"
        case .thanksgiving: return "leaf.arrow.triangle.circlepath"
        case .eid: return "moon.and.stars.fill"
        default: return "sparkles"
        }
    }

    var body: some View {
        if theme == .christmas {
            ChristmasTreeOrnamentView(height: height, showGifts: height >= 64)
        } else if theme.isFestival {
            let accent = Color(hex: theme.palette.darkAccent)
            let glow = theme.festivalSecondaryGlow
            Button {
                pulseCount += 1
                #if os(iOS)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                #endif
            } label: {
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [glow.opacity(0.32), accent.opacity(0.14), .clear],
                                             center: .center, startRadius: 2, endRadius: height * 0.48))
                    Circle()
                        .fill(Color(hex: theme.palette.darkSurface).opacity(0.75))
                        .overlay { Circle().strokeBorder(accent.opacity(0.48), lineWidth: 1) }
                        .frame(width: height * 0.72, height: height * 0.72)
                    Image(systemName: festivalSymbol)
                        .font(.system(size: height * 0.34, weight: .semibold))
                        .foregroundStyle(LinearGradient(colors: [accent, glow], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .frame(width: height * 0.82, height: height * 0.82)
                .scaleEffect(pulseCount.isMultiple(of: 2) ? 1.0 : 1.08)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: pulseCount)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(theme.title)
        }
    }
}

/// 跨平台三层景深飘雪、多节日差异化动态粒子（天灯、烟花、花瓣、音符等）与羽化雪地画布。
struct WinterSnowfallCanvas: View {
    var readTilt: () -> CGPoint = { .zero }
    var paused = false
    var horizonBottomOffset: CGFloat = 62
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("preferences.theme") private var themeRaw = "system"
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true

    var body: some View {
        let isDark = colorScheme == .dark
        let effective = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
        let _ = autoHoliday // 显式订阅自动节日开关变化
        let isChristmas = effective == .christmas
        let nonWintryFest = effective.isFestival && !effective.isWintry
        let frostHighlight = effective.isFestival
            ? Color(hex: effective.palette.darkAccent)
            : (isDark ? Color(red: 0.72, green: 0.90, blue: 1.0) : Color(red: 0.44, green: 0.72, blue: 0.96))
        let crystalCore = isDark ? Color.white : Color(red: 0.96, green: 0.99, blue: 1.0)
        let crystalTint = effective.isFestival
            ? Color(hex: effective.palette.darkAccent)
            : (isDark ? Color(red: 0.78, green: 0.94, blue: 1.0) : Color(red: 0.36, green: 0.64, blue: 0.90))
        let suspended = paused || reduceMotion || scenePhase != .active
        ZStack {
            LinearGradient(
                colors: [
                    frostHighlight.opacity(isDark ? (effective.isFestival ? 0.11 : 0.14) : 0.10),
                    frostHighlight.opacity(isDark ? 0.03 : 0.02),
                    .clear
                ],
                startPoint: .top,
                endPoint: .center
            )

            TimelineView(.animation(minimumInterval: 1.0 / 6.0, paused: suspended)) { context in
                let phase = suspended ? 0 : context.date.timeIntervalSinceReferenceDate
                let tilt = suspended ? CGPoint.zero : readTilt()
                let horizontalTilt = Double(tilt.x)
                let verticalTilt = Double(tilt.y)
                Canvas { graphics, size in
                    guard size.width > 0, size.height > 0 else { return }

                    if effective.isFestival {
                        let secondaryGlow = effective.festivalSecondaryGlow
                        let bokehSpots: [(CGFloat, CGFloat, CGFloat, Color)] = isChristmas
                            ? [
                                (0.14, 0.15, 62, Color(hex: 0xf4c85b)),
                                (0.84, 0.18, 68, Color(hex: 0xd82030)),
                                (0.22, 0.82, 68, Color(hex: 0x1aa85c)),
                                (0.82, 0.84, 58, Color(hex: 0xf4c85b)),
                              ]
                            : [
                                (0.16, 0.16, 62, secondaryGlow),
                                (0.84, 0.18, 66, crystalTint),
                                (0.80, 0.84, 58, secondaryGlow),
                            ]
                        for (idx, spot) in bokehSpots.enumerated() {
                            let pulse = 0.72 + 0.28 * sin(phase * 0.9 + Double(idx) * 1.4)
                            let cx = size.width * spot.0 + CGFloat(horizontalTilt * 14)
                            let cy = size.height * spot.1
                            let rect = CGRect(x: cx - spot.2, y: cy - spot.2, width: spot.2 * 2, height: spot.2 * 2)
                            graphics.fill(
                                Path(ellipseIn: rect),
                                with: .radialGradient(
                                    Gradient(colors: [spot.3.opacity(0.12 * pulse), .clear]),
                                    center: CGPoint(x: cx, y: cy),
                                    startRadius: 1,
                                    endRadius: spot.2
                                )
                            )
                        }
                    }

                    // 节日差异化粒子方向：天灯/情人节/音乐日/跨年上升，冬雪与落叶/花瓣自然飘落
                    let rises = effective == .spring || effective == .lantern || effective == .valentine || effective == .musicday
                    var coreFlakes = Path()
                    var tintFlakes = Path()
                    for index in 0..<26 {
                        let layer = index % 3
                        let seed = Double(index) * 1.37
                        let depthFactor = layer == 0 ? 0.45 : (layer == 1 ? 0.85 : 1.3)
                        let baseX = size.width * (Double((index * 197 + 41) % 499) / 499.0)
                        let sway = (7.0 * depthFactor) * sin(phase * (0.42 + Double(index % 4) * 0.11) + seed)
                        let wind = horizontalTilt * size.width * 0.14 * depthFactor
                        let x = (baseX + sway + wind + size.width * 2).truncatingRemainder(dividingBy: size.width + 24) - 12

                        let speed = (10.0 + Double((index * 7) % 10)) * depthFactor
                        let rawY = (Double(index * 173) + phase * speed).truncatingRemainder(dividingBy: size.height + 36)
                        let y = rises ? (size.height + 18 - rawY) : (rawY - 18)

                        let radius: CGFloat = layer == 0 ? 1.8 : (layer == 1 ? 3.2 : 4.8)
                        let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                        if effective.isFestival && index % 3 == 0 {
                            tintFlakes.addEllipse(in: rect)
                        } else if nonWintryFest {
                            if index % 2 == 0 { tintFlakes.addEllipse(in: rect) }
                            else { coreFlakes.addEllipse(in: rect) }
                        } else if index % 2 == 0 {
                            coreFlakes.addEllipse(in: rect)
                        } else {
                            tintFlakes.addEllipse(in: rect)
                        }
                    }
                    graphics.fill(coreFlakes, with: .color((nonWintryFest ? effective.festivalSecondaryGlow : crystalCore).opacity(nonWintryFest ? 0.52 : 0.46)))
                    graphics.fill(tintFlakes, with: .color(crystalTint.opacity(effective.isFestival ? 0.62 : 0.38)))

                    // 仅常规定式和冰雪节日底部铺设羽化贴地微雪，非冰雪节日保持干净通透底色
                    if !nonWintryFest {
                        let horizonY = max(44, size.height - horizonBottomOffset)
                        var drift = Path()
                        drift.move(to: CGPoint(x: 0, y: size.height))
                        drift.addLine(to: CGPoint(x: 0, y: horizonY - 4))
                        drift.addCurve(
                            to: CGPoint(x: size.width, y: horizonY - 2),
                            control1: CGPoint(x: size.width * 0.32 + horizontalTilt * 20, y: horizonY + 24),
                            control2: CGPoint(x: size.width * 0.68 + horizontalTilt * 20, y: horizonY + 18)
                        )
                        drift.addLine(to: CGPoint(x: size.width, y: size.height))
                        drift.closeSubpath()

                        graphics.fill(
                            drift,
                            with: .linearGradient(
                                Gradient(colors: [
                                    crystalCore.opacity(isDark ? 0.18 : 0.42),
                                    crystalCore.opacity(isDark ? 0.06 : 0.16),
                                    .clear
                                ]),
                                startPoint: CGPoint(x: size.width * 0.5, y: horizonY - 4),
                                endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                            )
                        )

                        let orbSpecs: [(base: Double, radius: CGFloat, lift: CGFloat)] = [
                            (0.16, 7.0, 10), (0.39, 5.5, 22), (0.64, 5.0, 24), (0.85, 7.5, 11)
                        ]
                        for (idx, orb) in orbSpecs.enumerated() {
                            let driftOffset = horizontalTilt * Double(14 + idx * 6)
                            let floatY = CGFloat(sin(phase * 1.1 + Double(idx) * 1.7) * 2.2)
                            let cx = size.width * orb.base + CGFloat(driftOffset)
                            let cy = horizonY + orb.lift + floatY + CGFloat(verticalTilt * 5)
                            let orbRect = CGRect(x: cx - orb.radius, y: cy - orb.radius,
                                                 width: orb.radius * 2, height: orb.radius * 2)
                            let orbTint = isChristmas && idx % 2 == 1 ? crystalTint : crystalCore
                            graphics.fill(
                                Path(ellipseIn: orbRect),
                                with: .radialGradient(
                                    Gradient(colors: [
                                        orbTint.opacity(isDark ? 0.34 : 0.54),
                                        orbTint.opacity(0.08),
                                        .clear
                                    ]),
                                    center: CGPoint(x: cx, y: cy),
                                    startRadius: 0.5,
                                    endRadius: orb.radius
                                )
                            )
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct WinterCardDecorationModifier: ViewModifier {
    let cornerRadius: CGFloat
    let capHeight: CGFloat
    let capOffset: CGFloat
    var variant: WinterSnowCapVariant = .plushMound
    var enabled: Bool = true
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.snowCapKey) private var winterSnowCap = WinterPreferences.defaultEnabled
    @AppStorage("preferences.theme") private var themeRaw = "system"
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true

    func body(content: Content) -> some View {
        let _ = (themeRaw, autoHoliday)
        let wintry = ThemeChoice.current.isWintry
        content
            .overlay {
                if enabled && wintry && winterFrost {
                    WinterFrostOverlay(cornerRadius: cornerRadius)
                }
            }
            .overlay(alignment: .top) {
                if enabled && wintry && winterSnowCap {
                    WinterSnowCapOverlay(cornerRadius: cornerRadius, height: capHeight, variant: variant)
                        .offset(y: capOffset)
                }
            }
    }
}

private struct ListeningFrostInputModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage("preferences.theme") private var themeRaw = "system"
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true

    func body(content: Content) -> some View {
        let _ = (themeRaw, autoHoliday)
        let isDark = colorScheme == .dark
        let frostActive = winterFrost && ThemeChoice.current.isWintry
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background {
                shape.fill(isDark ? Color.white.opacity(0.065) : Color.white.opacity(0.68))
            }
            .overlay {
                shape.strokeBorder(
                    Color.white.opacity(frostActive ? (isDark ? 0.38 : 0.90) : (isDark ? 0.16 : 0.6)),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .overlay {
                if frostActive {
                    WinterFrostOverlay(cornerRadius: cornerRadius)
                }
            }
    }
}

extension View {
    func winterCardDecoration(cornerRadius: CGFloat, capHeight: CGFloat = 8.0, capOffset: CGFloat = -6.5,
                              variant: WinterSnowCapVariant = .plushMound, enabled: Bool = true) -> some View {
        modifier(WinterCardDecorationModifier(cornerRadius: cornerRadius, capHeight: capHeight, capOffset: capOffset, variant: variant, enabled: enabled))
    }

    func listeningFrostInput(cornerRadius: CGFloat = 12) -> some View {
        modifier(ListeningFrostInputModifier(cornerRadius: cornerRadius))
    }
}

// （SearchableThemePickerView / SearchableLanguagePickerView 已拆分封装至 Shared/ThemePalettes.swift）
