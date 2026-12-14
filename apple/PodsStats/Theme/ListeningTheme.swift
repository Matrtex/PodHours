// 液态玻璃主题色板、字体排印与界面风格修饰器。

import SwiftUI
import UIKit

enum ListeningTheme {
    static var aurora: Bool { ThemeChoice.current == .aurora }

    private static func themeColor(_ lightKeyPath: KeyPath<ThemeChoice.Palette, UInt32>,
                                   _ darkKeyPath: KeyPath<ThemeChoice.Palette, UInt32>) -> Color {
        let palette = ThemeChoice.current.palette
        return Color.adaptive(light: palette[keyPath: lightKeyPath], dark: palette[keyPath: darkKeyPath])
    }

    static var background: Color { themeColor(\.lightBg, \.darkBg) }
    static var surface: Color { themeColor(\.lightSurface, \.darkSurface) }
    static var border: Color { themeColor(\.lightBorder, \.darkBorder) }
    static var text: Color { themeColor(\.lightText, \.darkText) }
    static var secondary: Color { themeColor(\.lightSecondary, \.darkSecondary) }
    static var accent: Color { themeColor(\.lightAccent, \.darkAccent) }
    /// 随用户所选主色调整第二色，供首页进度环、柱状图和背景共用。
    static var highlight: Color {
        let current = ThemeChoice.current
        if current.isFestival {
            return current.festivalSecondaryGlow
        }
        switch current {
        case .frost, .ocean, .indigo, .lavender: return mint
        case .plum, .rose, .sakura: return Color.adaptive(light: 0x6d50b4, dark: 0xb5acff)
        case .amber: return rose
        default: return blue
        }
    }
    static var accentFill: Color { accent.opacity(0.14) }
    static var calendarHigh: Color { accent }
    static let warning = Color.adaptive(light: 0xb84114, dark: 0xffb380)
    static let rose = Color.adaptive(light: 0xb02759, dark: 0xff8fbb)
    static let amber = Color.adaptive(light: 0x9a5804, dark: 0xffcb6b)
    static let mint = Color.adaptive(light: 0x0b7b66, dark: 0x7ce8d3)
    static let blue = Color.adaptive(light: 0x2d58b2, dark: 0x8bb4ff)
}

private struct ListeningContentWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var listeningContentWidth: CGFloat {
        get { self[ListeningContentWidthKey.self] }
        set { self[ListeningContentWidthKey.self] = newValue }
    }
}

struct ListeningPage<Content: View>: View {
    var onRefresh: (() async -> Void)? = nil
    var wallpaper: WallpaperPage? = nil
    var maximumWidth: CGFloat = .infinity
    var loadingMessage: String? = nil
    var usesStandaloneBackdrop = false
    @ViewBuilder let content: () -> Content
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @AppStorage(DisplayInsetsPreferences.autoKey) private var autoInsets = true
    @AppStorage(DisplayInsetsPreferences.topKey) private var manualInsetTop = 0.0
    @AppStorage(DisplayInsetsPreferences.bottomKey) private var manualInsetBottom = 0.0
    @AppStorage(DisplayInsetsPreferences.sideKey) private var manualInsetSide = 0.0
    @AppStorage(DisplayInsetsPreferences.cornerKey) private var manualInsetCorner = 0.0

    private var scroller: some View {
        GeometryReader { viewport in
            let horizontalPadding: CGFloat = horizontalSize == .regular ? 24 : 18
            let resolved = DisplayInsetsPreferences.resolveContentPadding(
                baseHorizontal: horizontalPadding,
                baseTop: 14,
                baseBottom: 32,
                systemInsets: viewport.safeAreaInsets,
                auto: autoInsets,
                top: manualInsetTop,
                bottom: manualInsetBottom,
                side: manualInsetSide,
                corner: manualInsetCorner
            )
            // iPad / 折叠屏阔屏默认全幅展开铺满视口，避免在大屏两侧留下大块空白区域。
            let pageWidth = maximumWidth.isFinite ? min(viewport.size.width, maximumWidth) : viewport.size.width
            let baseScroll = ScrollView {
                if let loadingMessage {
                    ProgressView(loadingMessage)
                        .tint(ListeningTheme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, resolved.leading)
                        .frame(maxWidth: .infinity, minHeight: viewport.size.height, alignment: .center)
                } else {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        content()
                    }
                    .environment(\.listeningContentWidth, max(0, pageWidth - resolved.leading - resolved.trailing))
                    .padding(resolved)
                    .frame(maxWidth: pageWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
            }
            if #available(iOS 18, *) {
                baseScroll.onScrollPhaseChange { oldPhase, phase in
                    if phase.isScrolling && !oldPhase.isScrolling {
                        DisplayFrameRateController.shared.boostInteraction(duration: 1.4)
                    }
                }
            } else {
                baseScroll
            }
        }
    }

    var body: some View {
        Group {
            if let onRefresh {
                scroller.refreshable { await onRefresh() }
            } else {
                scroller
            }
        }
        .foregroundStyle(ListeningTheme.text)
        .background {
            if usesStandaloneBackdrop {
                ListeningBackdrop(page: wallpaper).ignoresSafeArea()
            } else {
                Color.clear
            }
        }
    }
}

struct ListeningColumns<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing
    @Environment(\.listeningContentWidth) private var width
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = width >= 660 && !typeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
        layout {
            leading().frame(maxWidth: .infinity, alignment: .leading)
            trailing().frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ListeningBackdrop: View {
    let page: WallpaperPage?
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @AppStorage("preferences.wallpaper") private var photo = Data()
    @AppStorage("preferences.wallpaperPages") private var pages = ""
    @AppStorage("preferences.auroraFlowPages") private var auroraFlowPages = ""
    @AppStorage(WinterPreferences.snowfallKey) private var winterSnowfall = WinterPreferences.defaultEnabled
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue
    @Environment(\.colorScheme) private var colorScheme
    @State private var wallpaper: UIImage?

    private var selectedPhoto: Data? {
        guard let page, !photo.isEmpty,
              pages.split(separator: ",").contains(Substring(page.rawValue)) else { return nil }
        return photo
    }

    var body: some View {
        let _ = (themeRaw, autoHolidayTheme)
        let imageData = selectedPhoto
        let hasAuroraFlow = page.map { auroraFlowPages.split(separator: ",").contains(Substring($0.rawValue)) } ?? false
        let isAurora = ListeningTheme.aurora || uiStyleRaw == UIStyleMode.aurora.rawValue || hasAuroraFlow
        let isClassic = uiStyleRaw == UIStyleMode.classic.rawValue
        GeometryReader { geometry in
            ZStack {
                ListeningTheme.background
                if hasAuroraFlow && !minimalEffects {
                    LinearGradient(
                        colors: colorScheme == .dark
                            ? [Color(red: 0.05, green: 0.14, blue: 0.26), Color(red: 0.12, green: 0.07, blue: 0.24), Color(red: 0.04, green: 0.16, blue: 0.18)]
                            : [Color(red: 0.85, green: 0.94, blue: 0.99), Color(red: 0.91, green: 0.89, blue: 0.99), Color(red: 0.84, green: 0.97, blue: 0.94)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                if !isClassic && !minimalEffects {
                    AmbientGlassBackdrop(aurora: isAurora && imageData == nil)
                }
                if imageData != nil, let wallpaper {
                    Image(uiImage: wallpaper).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped().opacity(colorScheme == .dark ? 0.28 : 0.22)
                }
                if (winterSnowfall || ThemeChoice.current.isFestival) && !minimalEffects { WinterBackdrop() }
            }
        }
        .task(id: imageData) {
            // 背景只在来源改变时解码，异步预解压结束后再次检查页面是否仍需要它。
            guard let imageData, let image = UIImage(data: imageData) else {
                wallpaper = nil
                return
            }
            let prepared = await image.byPreparingForDisplay()
            if !Task.isCancelled { wallpaper = prepared ?? image }
        }
        .accessibilityHidden(true)
    }
}

struct ListeningHeading<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    init(title: String, subtitle: String? = nil, @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() }) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
    }

    var body: some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing()
        }
        .padding(.bottom, 2)
    }
}

extension View {
    func listeningSectionHeading() -> some View {
        font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    func listeningPanel(padding: CGFloat = 18, cornerRadius: CGFloat = 24) -> some View {
        modifier(ListeningPanelModifier(padding: padding, cornerRadius: cornerRadius))
    }

    func listeningSummaryPanel(_ tint: Color, highlight: Color, cornerRadius: CGFloat = 24,
                               snowVariant: WinterSnowCapVariant = .plushMound) -> some View {
        modifier(ListeningSummaryPanelModifier(tint: tint, highlight: highlight, cornerRadius: cornerRadius, snowVariant: snowVariant))
    }

    func listeningGlassControl(tint: Color = ListeningTheme.accent, selected: Bool = false,
                               interactive: Bool = false) -> some View {
        modifier(ListeningGlassControlModifier(tint: tint, selected: selected, interactive: interactive))
    }

    func listeningTintedTile(_ tint: Color, padding: CGFloat = 13, cornerRadius: CGFloat = 19) -> some View {
        modifier(ListeningTintedTileModifier(tint: tint, padding: padding, cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func listeningBarBackground(for placement: ToolbarPlacement) -> some View {
        // iOS 26 的导航由系统渲染，覆盖背景会压掉液态玻璃。
        if #available(iOS 26, *) {
            self
        } else {
            toolbarBackground(.ultraThinMaterial, for: placement)
                .toolbarBackground(.visible, for: placement)
        }
    }
}

/// 液态玻璃内容卡片容器：通透半透明材质 + 镜面高光渐变描边 + 柔和阴影。
private struct ListeningPanelModifier: ViewModifier {
    let padding: CGFloat
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35
    @AppStorage("preferences.cardTintStrength") private var cardTintStrength = 0.45

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let highContrast = contrast == .increased
        let lowGpu = reduceTransparency || highContrast || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let specularTop = highContrast ? ListeningTheme.text.opacity(0.65) : Color.white.opacity(isDark ? 0.22 : 0.85)
        let specularBottom = highContrast ? ListeningTheme.text.opacity(0.45) : ListeningTheme.border.opacity(isDark ? 0.35 : 0.45)
        let clampedTrans = max(0, min(1, cardTransparency))
        let clampedTint = max(0, min(1, cardTintStrength))
        let dynamicAlpha = (isDark ? 0.96 : 0.98) - clampedTrans * (isDark ? 0.62 : 0.50)

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                // 滚动卡片改用预合成半透高光材质并把阴影绑定在纯几何底层，彻底避免实时穿透模糊和离屏光栅化掉帧。
                shape
                    .fill(ListeningTheme.surface.opacity(lowGpu ? (isDark ? 0.98 : 0.99) : dynamicAlpha))
                    .shadow(color: Color.black.opacity(lowGpu ? 0.04 : (isDark ? 0.16 : 0.045)), radius: lowGpu ? 3 : 6, y: 2)
                    .overlay {
                        if !lowGpu {
                            shape.fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(isDark ? 0.07 : 0.36),
                                        .clear,
                                        ListeningTheme.accent.opacity(clampedTint * (isDark ? 0.11 : 0.07))
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        }
                    }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [specularTop, specularBottom],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: highContrast ? 1.6 : 1
                )
                .allowsHitTesting(false)
            }
    }
}

/// 焦点的液态玻璃主卡片：融入主题双色弥散光泽与更强高光边框。
private struct ListeningSummaryPanelModifier: ViewModifier {
    let tint: Color
    let highlight: Color
    let cornerRadius: CGFloat
    var snowVariant: WinterSnowCapVariant = .plushMound
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35
    @AppStorage("preferences.cardTintStrength") private var cardTintStrength = 0.45

    func body(content: Content) -> some View {
        let _ = autoHoliday
        let effective = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let isFest = effective.isFestival
        let highContrast = contrast == .increased
        let lowGpu = reduceTransparency || highContrast || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let isAurora = !minimalEffects && (ListeningTheme.aurora || uiStyleRaw == UIStyleMode.aurora.rawValue)
        let clampedTrans = max(0, min(1, cardTransparency))
        let tintScale = 0.45 + max(0, min(1, cardTintStrength)) * 1.15
        let dynamicAlpha = (isDark ? 0.94 : 0.97) - clampedTrans * (isDark ? 0.60 : 0.48)
        let specularTop = highContrast
            ? ListeningTheme.text.opacity(0.68)
            : (isFest ? Color(hex: effective.palette.darkAccent).opacity(0.48) : Color.white.opacity(isDark ? 0.34 : 0.92))

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background {
                shape
                    .fill(ListeningTheme.surface.opacity(lowGpu ? (isDark ? 0.96 : 0.98) : dynamicAlpha))
                    .shadow(color: tint.opacity(lowGpu ? 0.03 : (isDark ? 0.12 : 0.07)), radius: lowGpu ? 3 : 8, y: 3)
                    .overlay {
                        if !lowGpu {
                            shape.fill(LinearGradient(colors: [tint.opacity((isAurora ? 0.22 : (isDark ? 0.13 : 0.08)) * tintScale), .clear],
                                                      startPoint: .topLeading, endPoint: .bottom))
                            shape.fill(RadialGradient(colors: [highlight.opacity((isAurora ? 0.28 : (isDark ? 0.19 : 0.12)) * tintScale), .clear],
                                                      center: .topTrailing, startRadius: 8, endRadius: 240))
                        }
                    }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [specularTop, tint.opacity(0.32)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .winterCardDecoration(cornerRadius: cornerRadius, variant: snowVariant, enabled: !minimalEffects)
    }
}

/// 液态玻璃胶囊芯片修饰符：在 iOS 26 上使用原生 `.glassEffect`，旧版回退为精调胶囊材质。
private struct ListeningGlassControlModifier: ViewModifier {
    let tint: Color
    let selected: Bool
    let interactive: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if #available(iOS 26, *), !reduceTransparency {
            let glass = selected ? Glass.regular.tint(tint.opacity(0.22)) : Glass.regular
            content.glassEffect(glass.interactive(interactive), in: .capsule)
        } else {
            let fill = selected
                ? tint.opacity(colorScheme == .dark ? 0.24 : 0.16)
                : ListeningTheme.surface.opacity(reduceTransparency ? 1 : 0.78)
            content
                .background(fill, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(selected ? tint.opacity(0.5) : ListeningTheme.border.opacity(0.65), lineWidth: 1)
                        .allowsHitTesting(false)
                }
        }
    }
}

/// 带主题斜向光泽透染的液态玻璃功能磁贴，避免磁贴卡片同质化单调。
private struct ListeningTintedTileModifier: ViewModifier {
    let tint: Color
    let padding: CGFloat
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let lowGpu = reduceTransparency || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let clampedTrans = max(0, min(1, cardTransparency))
        let tileAlpha = (isDark ? 0.92 : 0.95) - clampedTrans * (isDark ? 0.56 : 0.44)
        let specularTop = Color.white.opacity(isDark ? 0.24 : 0.88)

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                shape
                    .fill(ListeningTheme.surface.opacity(lowGpu ? (isDark ? 0.94 : 0.97) : tileAlpha))
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [tint.opacity(isDark ? 0.16 : 0.12), .clear],
                                startPoint: .topTrailing,
                                endPoint: .bottomLeading
                            )
                        )
                    }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [specularTop, tint.opacity(0.28)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.9
                )
                .allowsHitTesting(false)
            }
    }
}

// （统一液态玻璃按钮、下拉组件与指标图表组件已拆分封装至 PodsStats/ListeningControls.swift）
