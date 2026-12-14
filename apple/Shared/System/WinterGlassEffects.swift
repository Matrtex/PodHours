// 冬季雪花、重力倾斜雪球、边缘结冰与顶部积雪视觉层。

import SwiftUI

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
            let clipRect = CGRect(origin: .zero, size: size)
            let clipPath = shape.path(in: clipRect)

            graphics.drawLayer { ctx in
                ctx.clip(to: clipPath)

                // 仅在右上角与左下角呈现非均匀斜向磨砂寒雾，右下角与左上角保持通透
                ctx.fill(
                    Path(clipRect),
                    with: .radialGradient(
                        Gradient(colors: [frostFog.opacity(isDark ? 0.18 : 0.20), frostFog.opacity(0.05), .clear]),
                        center: CGPoint(x: w, y: 0),
                        startRadius: 1,
                        endRadius: min(w * 0.36, 108)
                    )
                )
                ctx.fill(
                    Path(clipRect),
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
                    let spurCount = 2 + Int(hash(seedOffset) * 2.0)
                    for k in 0..<spurCount {
                        let t = min(0.86, max(0.18, 0.24 + CGFloat(k) * 0.26 + (hash(seedOffset + k + 1) - 0.5) * 0.1))
                        let bx = origin.x + (end.x - origin.x) * t
                        let by = origin.y + (end.y - origin.y) * t
                        for side in [-1.0, 1.0] {
                            if hash(seedOffset + k * 7 + (side > 0 ? 3 : 9)) < 0.65 {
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
                let topStart = w * 0.60
                for i in 0..<7 {
                    let t = CGFloat(i) / 6.0
                    let x0 = topStart + (w - topStart - 4) * t
                    let ang = CGFloat.pi * (0.56 + hash(20 + i) * 0.22)
                    let len = (7 + t * 18) * (0.8 + hash(30 + i) * 0.4)
                    addIceNeedle(&trCracks, origin: CGPoint(x: x0, y: 0.5), angle: ang, length: len, seedOffset: 100 + i * 13)
                }
                for i in 0..<7 {
                    let onTop = i % 2 == 0
                    let x0 = onTop ? (w - 2 - hash(200 + i) * 28) : (w - 0.5)
                    let y0 = onTop ? 0.5 : (2 + hash(220 + i) * min(32, h * 0.45))
                    let ang = CGFloat.pi * (onTop ? (0.62 + hash(240 + i) * 0.30) : (0.78 + hash(260 + i) * 0.34))
                    let len = 12 + hash(280 + i) * 20
                    addIceNeedle(&trCracks, origin: CGPoint(x: x0, y: y0), angle: ang, length: len, seedOffset: 300 + i * 17)
                }
                for i in 0..<4 {
                    let t = 1.0 - CGFloat(i) / 4.0
                    let y0 = min(h - 4, 24 + CGFloat(i) * (h * 0.15))
                    let ang = CGFloat.pi * (0.88 + hash(390 + i) * 0.24)
                    addIceNeedle(&trCracks, origin: CGPoint(x: w - 0.5, y: y0), angle: ang, length: 7 + t * 12, seedOffset: 400 + i * 11)
                }

                ctx.stroke(
                    trCracks,
                    with: .radialGradient(
                        Gradient(colors: [crystalTint.opacity(isDark ? 0.44 : 0.58), .clear]),
                        center: CGPoint(x: w, y: 0),
                        startRadius: 2,
                        endRadius: min(w * 0.36, 98)
                    ),
                    style: StrokeStyle(lineWidth: 0.52, lineCap: .butt)
                )

                var blCracks = Path()
                let blSeeds: [(CGPoint, CGFloat, CGFloat)] = [
                    (CGPoint(x: 1, y: h - 1), -.pi * 0.20, 26),
                    (CGPoint(x: 8, y: h - 0.5), -.pi * 0.31, 22),
                    (CGPoint(x: 0.5, y: h - 8), -.pi * 0.10, 22),
                    (CGPoint(x: 16, y: h - 0.5), -.pi * 0.38, 15)
                ]
                for (idx, item) in blSeeds.enumerated() {
                    addIceNeedle(&blCracks, origin: item.0, angle: item.1, length: item.2, seedOffset: 500 + idx * 19)
                }
                ctx.stroke(
                    blCracks,
                    with: .radialGradient(
                        Gradient(colors: [crystalTint.opacity(isDark ? 0.36 : 0.48), .clear]),
                        center: CGPoint(x: 0, y: h),
                        startRadius: 2,
                        endRadius: min(w * 0.24, 60)
                    ),
                    style: StrokeStyle(lineWidth: 0.48, lineCap: .butt)
                )

                let trRadius = min(w * 0.32, 94)
                let blRadius = min(w * 0.22, 62)
                var trDust = Path()
                for idx in 0..<36 {
                    let theta = CGFloat.pi * (0.50 + hash(idx * 3 + 1) * 0.50)
                    let dist = pow(hash(idx * 3 + 2), 2.0) * trRadius
                    let x = w + cos(theta) * dist
                    let y = sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                    guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                    let s: CGFloat = 0.65 + hash(idx * 3 + 3) * 0.55
                    trDust.addRect(CGRect(x: x, y: y, width: s, height: s))
                }
                ctx.fill(trDust, with: .color(crystalTint.opacity(isDark ? 0.36 : 0.46)))

                var blDust = Path()
                for idx in 120..<142 {
                    let theta = -CGFloat.pi * (hash(idx * 3 + 1) * 0.50)
                    let dist = pow(hash(idx * 3 + 2), 2.1) * blRadius
                    let x = cos(theta) * dist
                    let y = h + sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                    guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                    let s: CGFloat = 0.60 + hash(idx * 3 + 3) * 0.50
                    blDust.addRect(CGRect(x: x, y: y, width: s, height: s))
                }
                ctx.fill(blDust, with: .color(crystalTint.opacity(isDark ? 0.30 : 0.40)))
            }

            let borderPath = RoundedRectangle(cornerRadius: max(0, cornerRadius - 0.45), style: .continuous)
                .path(in: clipRect.insetBy(dx: 0.45, dy: 0.45))
            graphics.stroke(
                borderPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(isDark ? 0.30 : 0.78),
                        Color.white.opacity(isDark ? 0.10 : 0.34),
                        Color.white.opacity(isDark ? 0.24 : 0.68)
                    ]),
                    startPoint: CGPoint(x: w, y: 0),
                    endPoint: CGPoint(x: 0, y: h)
                ),
                lineWidth: 0.9
            )
        }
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

    private static func topArcDrop(at x: CGFloat, width: CGFloat, radius: CGFloat) -> (drop: CGFloat, cosSlope: CGFloat, nx: CGFloat) {
        let r = min(radius, width * 0.5)
        guard r > 1 else { return (0, 1, 0) }
        if x < r {
            let dx = r - x
            let dy = sqrt(max(0, r * r - dx * dx))
            return (r - dy, dy / r, -dx / r)
        }
        if x > width - r {
            let dx = x - (width - r)
            let dy = sqrt(max(0, r * r - dx * dx))
            return (r - dy, dy / r, dx / r)
        }
        return (0, 1, 0)
    }

    var body: some View {
        let _ = autoHoliday
        let effective = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
        let isDark = colorScheme == .dark
        let isChristmas = effective == .christmas
        let arcDrop = min(max(cornerRadius * 0.62, 4), 18)
        let totalHeight = height + arcDrop
        if effective.isWintry {
        GeometryReader { geo in
            let w = geo.size.width
            if w > 24 {
                let r = min(cornerRadius, w * 0.5)
                // 左右从圆角肩部开始起雪，沿连续圆弧平滑攀升并紧贴收尖，杜绝平底悬浮
                let edgeMargin = max(2.2, r * 0.20)
                let snowTop = isChristmas
                    ? Color(red: 1.0, green: 0.985, blue: 0.95)
                    : (isDark ? Color(red: 0.96, green: 0.98, blue: 1.0) : Color(red: 0.985, green: 0.995, blue: 1.0))
                let snowMid = Color(red: 0.86, green: 0.93, blue: 0.99)
                let snowBase = Color(red: 0.68, green: 0.83, blue: 0.97)

                Canvas { graphics, size in
                    let usable = size.width - edgeMargin * 2
                    guard usable > 16 else { return }

                    // 先通过奇偶填充裁剪出卡片外缘空间，免除离屏 .destinationOut 与 .drawingGroup() 二次缓冲开销
                    let innerInset: CGFloat = 0.6
                    let cardCutout = RoundedRectangle(cornerRadius: max(0, cornerRadius - innerInset), style: .continuous)
                        .path(in: CGRect(
                            x: innerInset,
                            y: height + innerInset,
                            width: max(1, size.width - innerInset * 2),
                            height: max(cornerRadius * 2.5, size.height * 2)
                        ))
                    var outsideClip = Path(CGRect(origin: .zero, size: size))
                    outsideClip.addPath(cardCutout)
                    graphics.clip(to: outsideClip, style: FillStyle(eoFill: true))

                    for patch in patches {
                        let px0 = edgeMargin + usable * patch.startFrac
                        let px1 = edgeMargin + usable * patch.endFrac
                        let span = px1 - px0
                        guard span > 10 else { continue }
                        let segs = max(20, Int(span / 10))
                        var topPts: [CGPoint] = []
                        var basePts: [CGPoint] = []

                        for i in 0...segs {
                            let t = CGFloat(i) / CGFloat(segs)
                            let x = px0 + span * t
                            let arc = Self.topArcDrop(at: x, width: size.width, radius: r)
                            let fade = pow(sin(CGFloat.pi * t), CGFloat(0.76))
                            let slopeAtten = 0.36 + 0.64 * arc.cosSlope
                            let thick = height * fade * slopeAtten * max(0.08, min(0.95, patch.shape(t)))
                            let topX = max(0.5, min(size.width - 0.5, x + arc.nx * thick * 0.25))
                            let topY = max(0.5, height + arc.drop - thick * (0.86 + 0.14 * arc.cosSlope))
                            let baseY = min(size.height, height + arc.drop + 1.8 * pow(sin(CGFloat.pi * t), CGFloat(0.35)))
                            topPts.append(CGPoint(x: topX, y: topY))
                            basePts.append(CGPoint(x: x, y: baseY))
                        }

                        var ridge = Path()
                        ridge.move(to: topPts[0])
                        for i in 1..<topPts.count {
                            let prev = topPts[i - 1]
                            let cur = topPts[i]
                            let mid = CGPoint(x: (prev.x + cur.x) * 0.5, y: (prev.y + cur.y) * 0.5)
                            ridge.addQuadCurve(to: mid, control: prev)
                        }
                        if let last = topPts.last { ridge.addLine(to: last) }

                        var cap = ridge
                        for pt in basePts.reversed() {
                            cap.addLine(to: pt)
                        }
                        cap.closeSubpath()

                        graphics.fill(
                            cap,
                            with: .linearGradient(
                                Gradient(colors: [
                                    snowTop.opacity(0.96),
                                    snowMid.opacity(isDark ? 0.90 : 0.95),
                                    snowBase.opacity(isDark ? 0.78 : 0.86)
                                ]),
                                startPoint: CGPoint(x: size.width * 0.5, y: 0),
                                endPoint: CGPoint(x: size.width * 0.5, y: height + min(arcDrop, 10))
                            )
                        )
                        graphics.stroke(ridge, with: .color(.white.opacity(0.85)), lineWidth: 0.7)
                    }
                }
                .frame(height: totalHeight)
            }
        }
        .frame(height: totalHeight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        }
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
    func winterCardDecoration(cornerRadius: CGFloat, capHeight: CGFloat = 8.0, capOffset: CGFloat? = nil,
                              variant: WinterSnowCapVariant = .plushMound, enabled: Bool = true) -> some View {
        modifier(WinterCardDecorationModifier(
            cornerRadius: cornerRadius,
            capHeight: capHeight,
            capOffset: capOffset ?? -capHeight,
            variant: variant,
            enabled: enabled
        ))
    }

    func listeningFrostInput(cornerRadius: CGFloat = 12) -> some View {
        modifier(ListeningFrostInputModifier(cornerRadius: cornerRadius))
    }
}

// （SearchableThemePickerView / SearchableLanguagePickerView 已拆分封装至 Shared/ThemePalettes.swift）
