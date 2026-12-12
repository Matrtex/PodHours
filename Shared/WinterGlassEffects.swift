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

/// 液态玻璃多套配色方案（兼容全部历史存档键值）。
enum ThemeChoice: String, CaseIterable, Identifiable {
    case system
    case light, frost, sakura, lavender, mint
    case dark, ocean, plum, indigo, aurora, forest, amber, rose

    var id: Self { self }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .frost, .sakura, .lavender, .mint: return .light
        case .dark, .ocean, .plum, .indigo, .aurora, .forest, .amber, .rose: return .dark
        }
    }

    var isLight: Bool { scheme == .light }

    var title: String {
        switch self {
        case .system: return L10n.text("跟随系统")
        case .light: return L10n.text("极光白")
        case .frost: return L10n.text("冰川蓝")
        case .sakura: return L10n.text("樱花雾")
        case .lavender: return L10n.text("薰衣草")
        case .mint: return L10n.text("薄荷冰")
        case .dark: return L10n.text("石墨黑")
        case .ocean: return L10n.text("深海蓝")
        case .plum: return L10n.text("暮色紫")
        case .indigo: return L10n.text("午夜靛")
        case .aurora: return L10n.text("极光墨")
        case .forest: return L10n.text("松林绿")
        case .amber: return L10n.text("琥珀金")
        case .rose: return L10n.text("玫瑰夜")
        }
    }

    var searchKeywords: String {
        switch self {
        case .system: return "system auto 跟随系统 默认 自动"
        case .light: return "white light aurora 极光白 浅色 白色 亮"
        case .frost: return "frost ice blue light 冰川蓝 浅色 雪 蓝"
        case .sakura: return "sakura pink rose light 樱花雾 浅色 粉色"
        case .lavender: return "lavender purple violet light 薰衣草 浅色 紫色"
        case .mint: return "mint cyan green light 薄荷冰 浅色 绿色"
        case .dark: return "dark graphite black 石墨黑 深色 暗黑"
        case .ocean: return "ocean deep sea blue dark 深海蓝 深色 蓝色"
        case .plum: return "plum twilight purple dark 暮色紫 深色 紫色"
        case .indigo: return "indigo midnight blue dark 午夜靛 深色 靛蓝"
        case .aurora: return "aurora northern lights dark 极光墨 深色 极光"
        case .forest: return "forest pine emerald green dark 松林绿 深色 绿色"
        case .amber: return "amber gold warm orange dark 琥珀金 深色 金色"
        case .rose: return "rose burgundy pink dark 玫瑰夜 深色 玫红"
        }
    }

    struct Palette {
        let lightBg: UInt32
        let darkBg: UInt32
        let lightSurface: UInt32
        let darkSurface: UInt32
        let lightBorder: UInt32
        let darkBorder: UInt32
        let lightText: UInt32
        let darkText: UInt32
        let lightSecondary: UInt32
        let darkSecondary: UInt32
        let lightAccent: UInt32
        let darkAccent: UInt32

        static func fixedLight(bg: UInt32, surface: UInt32, border: UInt32,
                               text: UInt32, secondary: UInt32, accent: UInt32) -> Palette {
            Palette(lightBg: bg, darkBg: bg, lightSurface: surface, darkSurface: surface,
                    lightBorder: border, darkBorder: border, lightText: text, darkText: text,
                    lightSecondary: secondary, darkSecondary: secondary, lightAccent: accent, darkAccent: accent)
        }

        static func fixedDark(bg: UInt32, surface: UInt32, border: UInt32,
                              text: UInt32, secondary: UInt32, accent: UInt32) -> Palette {
            Palette(lightBg: bg, darkBg: bg, lightSurface: surface, darkSurface: surface,
                    lightBorder: border, darkBorder: border, lightText: text, darkText: text,
                    lightSecondary: secondary, darkSecondary: secondary, lightAccent: accent, darkAccent: accent)
        }
    }

    var palette: Palette {
        switch self {
        case .system, .light, .dark:
            return Palette(
                lightBg: 0xeef3f6, darkBg: 0x0b0f14,
                lightSurface: 0xffffff, darkSurface: 0x161b22,
                lightBorder: 0xd4dde2, darkBorder: 0x2d3540,
                lightText: 0x101f22, darkText: 0xf3f6fa,
                lightSecondary: 0x4b5e63, darkSecondary: 0x9aa7b8,
                lightAccent: 0x087a69,
                darkAccent: 0x7ce8d3
            )
        case .aurora:
            return .fixedDark(bg: 0x0b1224, surface: 0x142036, border: 0x344963,
                              text: 0xf1fbff, secondary: 0xa7bcd3, accent: 0x78edd3)
        case .frost:
            return .fixedLight(bg: 0xebf3fb, surface: 0xffffff, border: 0xc8ddf2,
                               text: 0x0f2030, secondary: 0x486178, accent: 0x0f76d4)
        case .sakura:
            return .fixedLight(bg: 0xfbf1f5, surface: 0xffffff, border: 0xefd0dc,
                               text: 0x2a141d, secondary: 0x6f4c5a, accent: 0xc53b6e)
        case .lavender:
            return .fixedLight(bg: 0xf4effa, surface: 0xffffff, border: 0xdcd0ee,
                               text: 0x1c132b, secondary: 0x5a4c73, accent: 0x6b42ad)
        case .mint:
            return .fixedLight(bg: 0xecf6f2, surface: 0xffffff, border: 0xc6e4d9,
                               text: 0x0e241e, secondary: 0x45655c, accent: 0x0b7e64)
        case .ocean:
            return .fixedDark(bg: 0x08121a, surface: 0x11212d, border: 0x28455c,
                              text: 0xf1f7fc, secondary: 0x95b2c9, accent: 0x7fd4ff)
        case .plum:
            return .fixedDark(bg: 0x140e18, surface: 0x221728, border: 0x463052,
                              text: 0xf9f3fc, secondary: 0xc3a8cf, accent: 0xf1b8e6)
        case .indigo:
            return .fixedDark(bg: 0x0b1024, surface: 0x161d3a, border: 0x3b487d,
                              text: 0xf2f3ff, secondary: 0xb5bfe6, accent: 0x9cb0ff)
        case .forest:
            return .fixedDark(bg: 0x091511, surface: 0x11241c, border: 0x274d3d,
                              text: 0xf0faf4, secondary: 0x94bfa8, accent: 0x74e6aa)
        case .amber:
            return .fixedDark(bg: 0x16100a, surface: 0x261b12, border: 0x4d3724,
                              text: 0xfcf6ee, secondary: 0xc4ab8d, accent: 0xffbe5c)
        case .rose:
            return .fixedDark(bg: 0x190c14, surface: 0x2b1523, border: 0x542944,
                              text: 0xfdf2f8, secondary: 0xcda1ba, accent: 0xff8ec0)
        }
    }

    var previewColors: (Color, Color) {
        let p = palette
        if self == .system {
            return (Color(hex: p.lightBg), Color(hex: p.darkAccent))
        }
        return isLight
            ? (Color(hex: p.lightBg), Color(hex: p.lightAccent))
            : (Color(hex: p.darkSurface), Color(hex: p.darkAccent))
    }

    static var current: ThemeChoice {
        ThemeChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.theme") ?? "") ?? .system
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xff) / 255.0,
            green: Double((hex >> 8) & 0xff) / 255.0,
            blue: Double(hex & 0xff) / 255.0
        )
    }

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xff) / 255.0,
                           green: CGFloat((hex >> 8) & 0xff) / 255.0,
                           blue: CGFloat(hex & 0xff) / 255.0, alpha: 1)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(red: CGFloat((hex >> 16) & 0xff) / 255.0,
                           green: CGFloat((hex >> 8) & 0xff) / 255.0,
                           blue: CGFloat(hex & 0xff) / 255.0, alpha: 1)
        })
        #else
        return Color(hex: dark)
        #endif
    }
}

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
                let x = sin(Double(seed) * 12.9898 + 78.233) * 43758.5453
                return CGFloat(x - floor(x))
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

            // 细碎微方点冰晶雪尘
            let trRadius = min(w * 0.32, 94)
            let blRadius = min(w * 0.22, 62)
            for idx in 0..<115 {
                let theta = CGFloat.pi * (0.50 + hash(idx * 3 + 1) * 0.50)
                let dist = pow(hash(idx * 3 + 2), 2.0) * trRadius
                let x = w + cos(theta) * dist
                let y = sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                let s: CGFloat = 0.55 + hash(idx * 3 + 3) * 0.55
                let fade = max(0.10, 1.0 - dist / max(1, trRadius))
                graphics.fill(
                    Path(CGRect(x: x, y: y, width: s, height: s)),
                    with: .color(crystalTint.opacity((isDark ? 0.46 : 0.58) * fade))
                )
            }
            for idx in 120..<180 {
                let theta = -CGFloat.pi * (hash(idx * 3 + 1) * 0.50)
                let dist = pow(hash(idx * 3 + 2), 2.1) * blRadius
                let x = cos(theta) * dist
                let y = h + sin(theta) * (dist * min(0.85, h / max(w * 0.5, 40)))
                guard x > 0 && y > 0 && x < w - 1 && y < h - 1 else { continue }
                let s: CGFloat = 0.50 + hash(idx * 3 + 3) * 0.50
                let fade = max(0.10, 1.0 - dist / max(1, blRadius))
                graphics.fill(
                    Path(CGRect(x: x, y: y, width: s, height: s)),
                    with: .color(crystalTint.opacity((isDark ? 0.40 : 0.52) * fade))
                )
            }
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
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 贴合圆角容器顶部外侧沿线的薄雪丘（底边平直坐落于上边框外部正上方，上沿柔缓起伏）。
struct WinterSnowCapOverlay: View {
    let cornerRadius: CGFloat
    var height: CGFloat = 7
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        GeometryReader { geo in
            let w = geo.size.width
            if w > 24 {
                let inset = min(cornerRadius * 0.5, 11)
                let snowTop = isDark ? Color(red: 0.95, green: 0.97, blue: 1.0) : Color(red: 0.985, green: 0.995, blue: 1.0)
                let snowMid = Color(red: 0.84, green: 0.92, blue: 0.99)
                let snowBase = Color(red: 0.66, green: 0.81, blue: 0.96)

                ZStack(alignment: .bottom) {
                    Canvas { graphics, size in
                        let span = size.width - inset * 2
                        guard span > 12 else { return }
                        let h = size.height
                        let segs = max(18, Int(span / 16))
                        var pts: [CGPoint] = []
                        for i in 0...segs {
                            let t = CGFloat(i) / CGFloat(segs)
                            let x = inset + span * t
                            let fade = min(t / 0.08, (1 - t) / 0.08, 1.0)
                            let wave = 0.20 * sin(t * .pi * 11 + 0.4)
                                + 0.14 * cos(t * .pi * 19 + 1.1)
                                + 0.08 * sin(t * .pi * 27 + 2.0)
                            let drift = fade * max(0.18, min(0.92, 0.56 + wave))
                            pts.append(CGPoint(x: x, y: h * (1.0 - drift)))
                        }

                        var ridge = Path()
                        ridge.move(to: CGPoint(x: inset, y: h))
                        ridge.addQuadCurve(to: pts[0], control: CGPoint(x: inset + 2, y: h))
                        for i in 1..<pts.count {
                            let prev = pts[i - 1]
                            let cur = pts[i]
                            let mid = CGPoint(x: (prev.x + cur.x) * 0.5, y: (prev.y + cur.y) * 0.5)
                            ridge.addQuadCurve(to: mid, control: prev)
                        }
                        ridge.addLine(to: pts.last ?? CGPoint(x: size.width - inset, y: h))
                        ridge.addQuadCurve(to: CGPoint(x: size.width - inset, y: h),
                                           control: CGPoint(x: size.width - inset - 2, y: h))

                        var cap = ridge
                        cap.closeSubpath()

                        graphics.fill(
                            cap,
                            with: .linearGradient(
                                Gradient(colors: [
                                    snowTop.opacity(0.96),
                                    snowMid.opacity(isDark ? 0.90 : 0.95),
                                    snowBase.opacity(isDark ? 0.78 : 0.85)
                                ]),
                                startPoint: CGPoint(x: size.width * 0.5, y: 0),
                                endPoint: CGPoint(x: size.width * 0.5, y: h)
                            )
                        )
                        graphics.stroke(ridge, with: .color(.white.opacity(0.85)), lineWidth: 0.7)
                    }
                    .frame(height: height)
                }
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 跨平台三层景深飘雪、星芒闪烁、冰霜山丘与流体珠光微珠背景画布。
struct WinterSnowfallCanvas: View {
    var readTilt: () -> CGPoint = { .zero }
    var paused = false
    var horizonBottomOffset: CGFloat = 86
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        let frostHighlight = isDark
            ? Color(red: 0.72, green: 0.90, blue: 1.0)
            : Color(red: 0.44, green: 0.72, blue: 0.96)
        let crystalCore = isDark ? Color.white : Color(red: 0.96, green: 0.99, blue: 1.0)
        let crystalTint = isDark
            ? Color(red: 0.78, green: 0.94, blue: 1.0)
            : Color(red: 0.36, green: 0.64, blue: 0.90)
        let suspended = paused || reduceMotion || scenePhase != .active
        let flakeGradient = Gradient(colors: [crystalCore, crystalTint.opacity(0.48), .clear])

        ZStack {
            LinearGradient(
                colors: [
                    frostHighlight.opacity(isDark ? 0.18 : 0.14),
                    frostHighlight.opacity(isDark ? 0.06 : 0.04),
                    .clear
                ],
                startPoint: .top,
                endPoint: .center
            )

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: suspended)) { context in
                let phase = suspended ? 0 : context.date.timeIntervalSinceReferenceDate
                let tilt = suspended ? CGPoint.zero : readTilt()
                let horizontalTilt = Double(tilt.x)
                let verticalTilt = Double(tilt.y)
                Canvas { graphics, size in
                    guard size.width > 0, size.height > 0 else { return }

                    for index in 0..<88 {
                        let layer = index % 3
                        let seed = Double(index) * 1.37
                        let depthFactor = layer == 0 ? 0.45 : (layer == 1 ? 0.85 : 1.35)
                        let baseX = size.width * (Double((index * 197 + 41) % 499) / 499.0)
                        let sway = (8.0 * depthFactor) * sin(phase * (0.45 + Double(index % 4) * 0.12) + seed)
                        let wind = horizontalTilt * size.width * 0.16 * depthFactor
                        let x = (baseX + sway + wind + size.width * 2).truncatingRemainder(dividingBy: size.width + 24) - 12

                        let speed = (10.0 + Double((index * 7) % 11)) * depthFactor
                        let y = (Double(index * 173) + phase * speed).truncatingRemainder(dividingBy: size.height + 36) - 18

                        let radius: CGFloat = layer == 0 ? 1.8 : (layer == 1 ? 3.2 : 6.2)
                        let twinkle = 0.76 + 0.24 * sin(phase * 1.4 + seed * 2.1)
                        let alpha = (layer == 0 ? 0.34 : (layer == 1 ? 0.48 : 0.28)) * twinkle

                        let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                        if layer == 2 {
                            // 每个雪晶只改变局部透明度，复用同一渐变色标。
                            var flake = graphics
                            flake.opacity = alpha * 1.15
                            flake.fill(
                                Path(ellipseIn: rect),
                                with: .radialGradient(flakeGradient, center: CGPoint(x: x, y: y), startRadius: 0, endRadius: radius)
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

                    let horizonY = max(40, size.height - horizonBottomOffset)
                    var drift = Path()
                    drift.move(to: CGPoint(x: 0, y: size.height))
                    drift.addLine(to: CGPoint(x: 0, y: horizonY + 14))
                    drift.addCurve(
                        to: CGPoint(x: size.width, y: horizonY + 6),
                        control1: CGPoint(x: size.width * 0.32 + horizontalTilt * 24, y: horizonY - 18),
                        control2: CGPoint(x: size.width * 0.68 + horizontalTilt * 24, y: horizonY + 30)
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

                    var ridge = Path()
                    ridge.move(to: CGPoint(x: 0, y: horizonY + 14))
                    ridge.addCurve(
                        to: CGPoint(x: size.width, y: horizonY + 6),
                        control1: CGPoint(x: size.width * 0.32 + horizontalTilt * 24, y: horizonY - 18),
                        control2: CGPoint(x: size.width * 0.68 + horizontalTilt * 24, y: horizonY + 30)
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

                    let orbSpecs: [(base: Double, radius: CGFloat, lift: CGFloat)] = [
                        (0.18, 6.5, 4), (0.39, 9.0, -3), (0.64, 5.5, 6), (0.83, 8.0, -1)
                    ]
                    for (idx, orb) in orbSpecs.enumerated() {
                        let driftOffset = horizontalTilt * Double(18 + idx * 8)
                        let floatY = CGFloat(sin(phase * 1.1 + Double(idx) * 1.7) * 2.6)
                        let cx = size.width * orb.base + CGFloat(driftOffset)
                        let cy = horizonY + 14 + orb.lift + floatY + CGFloat(verticalTilt * 6)
                        let orbRect = CGRect(x: cx - orb.radius, y: cy - orb.radius,
                                             width: orb.radius * 2, height: orb.radius * 2)

                        graphics.fill(
                            Path(ellipseIn: orbRect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    crystalCore.opacity(isDark ? 0.38 : 0.62),
                                    crystalTint.opacity(isDark ? 0.14 : 0.24),
                                    .clear
                                ]),
                                center: CGPoint(x: cx - orb.radius * 0.28, y: cy - orb.radius * 0.28),
                                startRadius: 0.5,
                                endRadius: orb.radius * 1.1
                            )
                        )
                        graphics.stroke(
                            Path(ellipseIn: orbRect),
                            with: .linearGradient(
                                Gradient(colors: [crystalCore.opacity(isDark ? 0.45 : 0.8), .clear]),
                                startPoint: CGPoint(x: orbRect.minX, y: orbRect.minY),
                                endPoint: CGPoint(x: orbRect.maxX, y: orbRect.maxY)
                            ),
                            lineWidth: 0.85
                        )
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
    var enabled: Bool = true
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.snowCapKey) private var winterSnowCap = WinterPreferences.defaultEnabled

    func body(content: Content) -> some View {
        content
            .overlay {
                if enabled && winterFrost {
                    WinterFrostOverlay(cornerRadius: cornerRadius)
                }
            }
            .overlay(alignment: .top) {
                if enabled && winterSnowCap {
                    WinterSnowCapOverlay(cornerRadius: cornerRadius, height: capHeight)
                        .offset(y: capOffset)
                }
            }
    }
}

private struct ListeningFrostInputModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled

    func body(content: Content) -> some View {
        let isDark = colorScheme == .dark
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background {
                shape.fill(isDark ? Color.white.opacity(0.065) : Color.white.opacity(0.68))
            }
            .overlay {
                shape.strokeBorder(
                    Color.white.opacity(winterFrost ? (isDark ? 0.38 : 0.90) : (isDark ? 0.16 : 0.6)),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .modifier(WinterCardDecorationModifier(cornerRadius: cornerRadius, capHeight: 5.5, capOffset: -4.5))
    }
}

extension View {
    func winterCardDecoration(cornerRadius: CGFloat, capHeight: CGFloat = 7.0, capOffset: CGFloat = -6.0, enabled: Bool = true) -> some View {
        modifier(WinterCardDecorationModifier(cornerRadius: cornerRadius, capHeight: capHeight, capOffset: capOffset, enabled: enabled))
    }

    func listeningFrostInput(cornerRadius: CGFloat = 12) -> some View {
        modifier(ListeningFrostInputModifier(cornerRadius: cornerRadius))
    }
}

/// 带搜索栏的双色主题配色选择器弹窗（覆盖全部 14 项配色）。
struct SearchableThemePickerView: View {
    @Binding var selection: ThemeChoice
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filteredThemes: [ThemeChoice] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ThemeChoice.allCases }
        return ThemeChoice.allCases.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || $0.searchKeywords.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredThemes) { choice in
                    Button {
                        selection = choice
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            let colors = choice.previewColors
                            Circle()
                                .fill(LinearGradient(colors: [colors.0, colors.1],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 24, height: 24)
                                .overlay {
                                    Circle().strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.8)
                                }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(choice.title)
                                    .foregroundStyle(.primary)
                                if let scheme = choice.scheme {
                                    Text(L10n.text(scheme == .light ? "浅色" : "深色"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if selection == choice {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索配色"))
            .navigationTitle(L10n.text("主题"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
    }
}

/// 带搜索栏的全球多语言选择器弹窗（仅以地球图标示入口，支持中/英/原名与代码检索）。
struct SearchableLanguagePickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private static let searchHints: [String: String] = [
        "zh-Hans": "simplified chinese 汉语 中文 cn",
        "zh-Hant": "traditional chinese 繁体 中文 tw hk",
        "en": "english 英文 英语 us uk",
        "ja": "japanese 日文 日语 jp",
        "ko": "korean 韩文 韩语 朝鲜语 kr",
        "fr": "french 法文 法语",
        "de": "german 德文 德语",
        "es": "spanish 西班牙文 西班牙语",
        "pt-BR": "portuguese 葡萄牙文 葡萄牙语 brazil",
        "ru": "russian 俄文 俄语",
        "ar": "arabic 阿拉伯文 阿拉伯语"
    ]

    private var filteredLanguages: [(code: String, label: String)] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return L10n.languages }
        return L10n.languages.filter { item in
            item.label.localizedCaseInsensitiveContains(trimmed)
                || item.code.localizedCaseInsensitiveContains(trimmed)
                || (Self.searchHints[item.code]?.localizedCaseInsensitiveContains(trimmed) == true)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredLanguages, id: \.code) { language in
                    Button {
                        selection = language.code
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.label)
                                    .foregroundStyle(.primary)
                                Text(language.code)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selection == language.code {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索语言"))
            .navigationTitle(L10n.text("语言"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
    }
}
