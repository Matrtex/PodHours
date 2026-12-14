// 全球 15 节日专属挂件、圣诞树与灯效装饰视图。

import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// 从应用资源包缓存开源圣诞树插画（Site Christmas Tree · slim-elegant，MIT License），避免重绘反复解码。
private enum ChristmasTreeArtwork {
    #if canImport(UIKit)
    static let platformImage: UIImage? = {
        guard let url = Bundle.main.url(forResource: "christmas-tree", withExtension: "png") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()
    #elseif canImport(AppKit)
    static let platformImage: NSImage? = {
        guard let url = Bundle.main.url(forResource: "christmas-tree", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }()
    #endif

    @ViewBuilder
    static var imageView: some View {
        #if canImport(UIKit)
        if let image = platformImage {
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        }
        #elseif canImport(AppKit)
        if let image = platformImage {
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        }
        #endif
    }
}

/// 开源精选圣诞树插画装饰视图（支持柔和星辉呼吸光晕与点击交互切换灯效）。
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
        let artwork = Group {
            if canAnimate {
                TimelineView(.animation(minimumInterval: 0.45, paused: false)) { context in
                    treeStage(pulse: 0.55 + 0.45 * sin(context.date.timeIntervalSinceReferenceDate * 2.2))
                }
            } else {
                treeStage(pulse: lightsTwinkle ? 0.85 : 0.25)
            }
        }
        let content = artwork
            .frame(width: height * (200.0 / 220.0), height: height)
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

    private func treeStage(pulse: Double) -> some View {
        let _ = showGifts
        return ZStack {
            // 底层暖金与松绿柔和氛围光晕，烘托插画层次
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.98, green: 0.80, blue: 0.38).opacity(0.22 * pulse),
                            Color(red: 0.85, green: 0.18, blue: 0.24).opacity(0.10 * pulse),
                            .clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: height * 0.46
                    )
                )
                .padding(.top, height * 0.12)

            ChristmasTreeArtwork.imageView
                .shadow(color: Color.black.opacity(0.32), radius: max(3, height * 0.08), y: max(2, height * 0.04))

            // 树顶伯利恒金星柔和光环
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.88, blue: 0.48).opacity(0.45 * pulse),
                            .clear
                        ],
                        center: .center,
                        startRadius: 1,
                        endRadius: max(8, height * 0.14)
                    )
                )
                .frame(width: max(16, height * 0.28), height: max(16, height * 0.28))
                .offset(y: -height * 0.38)
                .allowsHitTesting(false)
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
