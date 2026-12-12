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
        switch ThemeChoice.current {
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
    var maximumWidth: CGFloat = 860
    var loadingMessage: String? = nil
    var usesStandaloneBackdrop = false
    @ViewBuilder let content: () -> Content
    @Environment(\.horizontalSizeClass) private var horizontalSize

    private var scroller: some View {
        GeometryReader { viewport in
            let horizontalPadding: CGFloat = horizontalSize == .regular ? 32 : 18
            let pageWidth = min(viewport.size.width, horizontalSize == .regular ? maximumWidth : 640)
            ScrollView {
                if let loadingMessage {
                    ProgressView(loadingMessage)
                        .tint(ListeningTheme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, horizontalPadding)
                        .frame(maxWidth: .infinity, minHeight: viewport.size.height, alignment: .center)
                } else {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        content()
                    }
                    .environment(\.listeningContentWidth, max(0, pageWidth - horizontalPadding * 2))
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, 14)
                    .padding(.bottom, 32)
                    .frame(maxWidth: pageWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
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
    @AppStorage("preferences.wallpaper") private var photo = Data()
    @AppStorage("preferences.wallpaperPages") private var pages = ""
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
        let imageData = selectedPhoto
        let isAurora = ListeningTheme.aurora || uiStyleRaw == UIStyleMode.aurora.rawValue
        let isClassic = uiStyleRaw == UIStyleMode.classic.rawValue
        GeometryReader { geometry in
            ZStack {
                ListeningTheme.background
                if !isClassic && !minimalEffects {
                    AmbientGlassBackdrop(aurora: isAurora && imageData == nil)
                }
                if imageData != nil, let wallpaper {
                    Image(uiImage: wallpaper).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped().opacity(colorScheme == .dark ? 0.28 : 0.22)
                }
                if winterSnowfall && !minimalEffects { WinterBackdrop() }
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

    func listeningSummaryPanel(_ tint: Color, highlight: Color, cornerRadius: CGFloat = 24) -> some View {
        modifier(ListeningSummaryPanelModifier(tint: tint, highlight: highlight, cornerRadius: cornerRadius))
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

    func listeningActionStyle(prominent: Bool = false) -> some View {
        modifier(ListeningActionStyle(prominent: prominent))
    }

    func listeningSegmentedPicker() -> some View {
        modifier(ListeningSegmentedPicker())
    }
}

/// 液态玻璃内容卡片容器：通透半透明材质 + 镜面高光渐变描边 + 柔和阴影。
private struct ListeningPanelModifier: ViewModifier {
    let padding: CGFloat
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let lowGpu = reduceTransparency || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let specularTop = Color.white.opacity(isDark ? 0.22 : 0.85)
        let specularBottom = ListeningTheme.border.opacity(isDark ? 0.35 : 0.45)

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                if lowGpu {
                    shape.fill(ListeningTheme.surface.opacity(isDark ? 0.94 : 0.97))
                } else {
                    shape.fill(.ultraThinMaterial)
                        .overlay {
                            shape.fill(ListeningTheme.surface.opacity(isDark ? 0.36 : 0.44))
                        }
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [specularTop, specularBottom],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .shadow(color: Color.black.opacity(lowGpu ? 0.08 : (isDark ? 0.22 : 0.05)), radius: lowGpu ? 6 : 14, y: 5)
    }
}

/// 焦点的液态玻璃主卡片：融入主题双色弥散光泽与更强高光边框。
private struct ListeningSummaryPanelModifier: ViewModifier {
    let tint: Color
    let highlight: Color
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @AppStorage("preferences.uiStyle") private var uiStyleRaw = UIStyleMode.standard.rawValue

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let lowGpu = reduceTransparency || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let isAurora = !minimalEffects && (ListeningTheme.aurora || uiStyleRaw == UIStyleMode.aurora.rawValue)
        let specularTop = Color.white.opacity(isDark ? 0.34 : 0.92)

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background {
                Group {
                    if lowGpu {
                        shape.fill(ListeningTheme.surface.opacity(isDark ? 0.94 : 0.97))
                    } else {
                        shape.fill(.thinMaterial)
                            .overlay {
                                shape.fill(ListeningTheme.surface.opacity(isDark ? 0.28 : 0.38))
                            }
                    }
                }
                .overlay {
                    shape.fill(LinearGradient(colors: [tint.opacity(isAurora ? 0.22 : (isDark ? 0.13 : 0.08)), .clear],
                                              startPoint: .topLeading, endPoint: .bottom))
                    shape.fill(RadialGradient(colors: [highlight.opacity(isAurora ? 0.28 : (isDark ? 0.19 : 0.12)), .clear],
                                              center: .topTrailing, startRadius: 8, endRadius: 240))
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
            .winterCardDecoration(cornerRadius: cornerRadius, enabled: !minimalEffects)
            .shadow(color: tint.opacity(lowGpu ? 0.05 : (isDark ? 0.14 : 0.09)), radius: lowGpu ? 6 : 18, y: 7)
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

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        let lowGpu = reduceTransparency || minimalEffects || uiStyleRaw == UIStyleMode.classic.rawValue
        let specularTop = Color.white.opacity(isDark ? 0.24 : 0.88)

        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background {
                Group {
                    if lowGpu {
                        shape.fill(ListeningTheme.surface.opacity(isDark ? 0.94 : 0.97))
                    } else {
                        shape.fill(.ultraThinMaterial)
                            .overlay {
                                shape.fill(ListeningTheme.surface.opacity(isDark ? 0.34 : 0.42))
                            }
                    }
                }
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
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .shadow(color: tint.opacity(lowGpu ? 0.04 : (isDark ? 0.10 : 0.06)), radius: lowGpu ? 5 : 12, y: 4)
    }
}

/// 分段控件无法折行，译文或字号超出可用宽度时改用系统菜单。
private struct ListeningSegmentedPicker: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
        } else {
            ViewThatFits(in: .horizontal) {
                content.pickerStyle(.segmented)
                content.pickerStyle(.menu)
            }
        }
    }
}

struct ListeningThemePicker: View {
    let title: String
    @Binding var selection: ThemeChoice
    @State private var showsPicker = false

    var body: some View {
        Button { showsPicker = true } label: {
            HStack(spacing: 10) {
                Text(title)
                Spacer(minLength: 12)
                HStack(spacing: 6) {
                    let colors = selection.previewColors
                    Circle()
                        .fill(LinearGradient(colors: [colors.0, colors.1],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 16, height: 16)
                        .overlay { Circle().strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.7) }
                    Text(selection.title)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(ListeningTheme.accent)
            }
            .foregroundStyle(ListeningTheme.text)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showsPicker) {
            SearchableThemePickerView(selection: $selection)
        }
        .accessibilityLabel(title)
        .accessibilityValue(selection.title)
    }
}

struct ListeningLanguagePicker: View {
    let title: String
    @Binding var selection: String
    @State private var showsPicker = false

    private var selectedName: String {
        L10n.languages.first { $0.code == selection }?.label ?? selection
    }

    var body: some View {
        Button { showsPicker = true } label: {
            HStack {
                Text(title)
                Spacer(minLength: 12)
                HStack(spacing: 6) {
                    Image(systemName: "globe")
                        .imageScale(.medium)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(ListeningTheme.accent)
            }
            .foregroundStyle(ListeningTheme.text)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showsPicker) {
            SearchableLanguagePickerView(selection: $selection)
        }
        .accessibilityLabel(title)
        .accessibilityValue(selectedName)
    }
}

private struct ListeningActionStyle: ViewModifier {
    let prominent: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if #available(iOS 26, *), !reduceTransparency {
            if prominent {
                content
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.glassProminent)
                    .controlSize(.regular)
            } else {
                content
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.glass)
                    .controlSize(.regular)
            }
        } else {
            content
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(prominent ? Color.white : ListeningTheme.text)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(minHeight: 42)
                .background {
                    if prominent {
                        Capsule()
                            .fill(LinearGradient(colors: [ListeningTheme.accent, ListeningTheme.highlight.opacity(0.85)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    } else {
                        Capsule()
                            .fill(ListeningTheme.surface.opacity(colorScheme == .dark ? 0.78 : 0.92))
                    }
                }
                .overlay {
                    Capsule()
                        .strokeBorder(prominent ? Color.white.opacity(0.28) : ListeningTheme.border.opacity(0.72), lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .buttonStyle(ListeningPressStyle())
        }
    }
}

/// 全局统一圆形图标按钮样式：用于顶栏、关闭钮、切歌/切卡箭头等所有独立图标操作按钮。
struct ListeningCircleButtonStyle: ButtonStyle {
    var size: CGFloat = 38
    var prominent: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        let isDark = colorScheme == .dark
        configuration.label
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(prominent ? Color.white : ListeningTheme.text)
            .frame(width: size, height: size)
            .background {
                if prominent {
                    Circle().fill(ListeningTheme.accent)
                } else {
                    Circle().fill(ListeningTheme.surface.opacity(isDark ? 0.72 : 0.88))
                }
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        LinearGradient(colors: [
                            Color.white.opacity(isDark ? 0.28 : 0.90),
                            ListeningTheme.border.opacity(0.45)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
            }
            .contentShape(Circle())
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.93 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct ListeningPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.84 : 1)
            .brightness(configuration.isPressed ? 0.04 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.968 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct ListeningSummary: View {
    let title: String
    let seconds: Double
    let detail: String?
    var tint = ListeningTheme.text
    @ScaledMetric(relativeTo: .largeTitle) private var figureSize: CGFloat = 48
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.secondary)
            layout {
                ForEach(Fmt.durationParts(seconds), id: \.unit) { part in
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(part.value, format: .number.locale(L10n.locale))
                            .font(.system(size: figureSize, weight: .bold, design: .rounded))
                            .foregroundStyle(tint)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                            .contentTransition(reduceMotion ? .identity : .numericText())
                            .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: part.value)
                        Text(part.unit)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(ListeningTheme.secondary)
                            .fixedSize()
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Fmt.hm(seconds))
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
}

struct ListeningActivityStrip: View {
    let hourly: [Int: Double]
    let tint: Color
    let highlight: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        let buckets = (0..<24).map { hourly[$0, default: 0] }
        let peak = max(1, buckets.max() ?? 0)
        HStack(spacing: 3) {
            ForEach(buckets.indices, id: \.self) { hour in
                let fraction = buckets[hour] / peak
                Capsule()
                    .fill(LinearGradient(colors: [highlight, tint], startPoint: .top, endPoint: .bottom))
                    .opacity(0.2 + 0.8 * fraction)
                    .frame(maxWidth: .infinity)
                    .frame(height: appeared || reduceMotion ? 3 + 22 * CGFloat(fraction) : 3)
                    .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.78).delay(Double(hour) * 0.014),
                               value: appeared)
            }
        }
        .frame(height: 25)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: buckets)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
    }
}

struct DurationPanel: View {
    let title: String
    let seconds: Double
    var symbol: String? = nil
    var detail: String? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var durationSize: CGFloat = 38

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                Text(Fmt.hm(seconds))
                    .font(.system(size: durationSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ListeningTheme.text)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.62)
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(ListeningTheme.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let symbol, !typeSize.isAccessibilitySize {
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(ListeningTheme.accent)
                    .frame(width: 56, height: 56)
                    .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityHidden(true)
            }
        }
        .listeningPanel(padding: 18)
    }
}

struct ListeningMetrics: View {
    let values: [(label: String, value: String)]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let count = typeSize >= .xxLarge ? 1 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: count),
                  alignment: .leading, spacing: 14) {
            ForEach(values, id: \.label) { metric in
                VStack(alignment: .leading, spacing: 4) {
                    Text(metric.label)
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                    Text(metric.value)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(ListeningTheme.text)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        .minimumScaleFactor(0.72)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct ListeningEmptyState: View {
    let title: String
    var symbol = "headphones"
    var detail: String? = nil
    var tint = ListeningTheme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            Text(title).font(.headline)
            if let detail {
                Text(detail).font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
    }
}

struct ListeningRecord: View {
    let title: String
    let value: String
    let detail: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline)
                Text(detail).font(.caption).foregroundStyle(ListeningTheme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(ListeningTheme.text)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct ListeningBars: View {
    let data: [(label: String, seconds: Double)]
    let height: CGFloat
    var minimumBarWidth: CGFloat = 0
    var showsLabels = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        let maximum = max(data.map(\.seconds).max() ?? 0, 1)
        HStack(alignment: .top, spacing: 4) {
            ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                let targetHeight = max(3, height * CGFloat(item.seconds / maximum))
                VStack(spacing: 6) {
                    Capsule()
                        .fill(item.seconds > 0 ? ListeningTheme.accent : ListeningTheme.border.opacity(0.6))
                        .frame(height: appeared || reduceMotion ? targetHeight : 3)
                        .frame(height: height, alignment: .bottom)
                        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.78).delay(Double(index) * 0.02),
                                   value: appeared)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: item.seconds / maximum)
                    if showsLabels {
                        Text(item.label)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.74)
                    }
                }
                .frame(minWidth: minimumBarWidth, maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(item.label)
                .accessibilityValue(Fmt.hm(item.seconds))
            }
        }
        .onAppear { appeared = true }
    }
}
