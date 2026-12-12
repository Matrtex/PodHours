import SwiftUI
import UIKit

enum ListeningTheme {
    private static var lavender: Bool { UserDefaults.standard.string(forKey: "preferences.theme") == ThemeChoice.lavender.rawValue }
    static var aurora: Bool { UserDefaults.standard.string(forKey: "preferences.theme") == ThemeChoice.aurora.rawValue }
    static var background: Color {
        lavender ? adaptive(0xf5f0fa, 0x17131c) : adaptive(0xf6f5f2, 0x121517, indigo: 0x10142a)
    }
    static var surface: Color { adaptive(0xffffff, 0x1c2022, indigo: 0x1b2140) }
    static var border: Color { adaptive(0xe3e5e3, 0x343b3e, indigo: 0x515b8c) }
    static var text: Color { adaptive(0x1a2021, 0xf3f5f5, indigo: 0xf2f3ff) }
    static var secondary: Color { adaptive(0x515c5f, 0xb8c2c4, indigo: 0xbfc7e7) }
    static var accent: Color {
        if aurora { return adaptive(0x14685d, 0x88f3d6) }
        if lavender { return adaptive(0x643da3, 0xd4b1fa) }
        return adaptive(0x1c665f, 0x9bddd2, indigo: 0xa8b7ff)
    }
    static var accentFill: Color { accent.opacity(0.13) }
    static var calendarHigh: Color { accent }
    static let warning = adaptive(0xa34512, 0xffb889)
    static let rose = adaptive(0xa62b5a, 0xff94bb)
    static let amber = adaptive(0x895105, 0xffca72)
    static let mint = adaptive(0x146c5a, 0x73edcb)
    static let blue = adaptive(0x3459a9, 0x98b7ff)

    private static func adaptive(_ light: UInt32, _ dark: UInt32, indigo: UInt32? = nil) -> Color {
        let selected = indigo.flatMap { color in
            UserDefaults.standard.string(forKey: "preferences.theme") == ThemeChoice.indigo.rawValue ? color : nil
        }
        return Color(uiColor: UIColor { trait in
            let color = selected ?? (trait.userInterfaceStyle == .dark ? dark : light)
            return UIColor(red: CGFloat((color >> 16) & 255) / 255,
                           green: CGFloat((color >> 8) & 255) / 255,
                           blue: CGFloat(color & 255) / 255, alpha: 1)
        })
    }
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
    @ViewBuilder let content: () -> Content
    @Environment(\.horizontalSizeClass) private var horizontalSize

    private var scroller: some View {
        GeometryReader { viewport in
            let horizontalPadding: CGFloat = horizontalSize == .regular ? 32 : 20
            let pageWidth = min(viewport.size.width, horizontalSize == .regular ? maximumWidth : 640)
            ScrollView {
                if let loadingMessage {
                    ProgressView(loadingMessage)
                        .tint(ListeningTheme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, horizontalPadding)
                        .frame(maxWidth: .infinity, minHeight: viewport.size.height, alignment: .center)
                } else {
                    LazyVStack(alignment: .leading, spacing: 18) {
                        content()
                    }
                    .environment(\.listeningContentWidth, max(0, pageWidth - horizontalPadding * 2))
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, 16)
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
        .background { ListeningBackdrop(page: wallpaper).ignoresSafeArea() }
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

private struct ListeningBackdrop: View {
    let page: WallpaperPage?
    @AppStorage("preferences.wallpaper") private var photo = Data()
    @AppStorage("preferences.wallpaperPages") private var pages = ""
    @AppStorage("preferences.winterScene") private var winterScene = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ListeningTheme.background
                if let page, pages.split(separator: ",").contains(Substring(page.rawValue)),
                   let image = UIImage(data: photo) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped().opacity(colorScheme == .dark ? 0.27 : 0.21)
                } else if ListeningTheme.aurora {
                    AuroraBackdrop()
                }
                if page == .today && winterScene { WinterBackdrop() }
            }
        }
        .accessibilityHidden(true)
    }
}

struct ListeningHeading: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(ListeningTheme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 2)
    }
}

extension View {
    func listeningSectionHeading() -> some View {
        font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    func listeningPanel(padding: CGFloat = 16) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(ListeningTheme.surface, in: shape)
            .overlay { shape.strokeBorder(ListeningTheme.border.opacity(0.75)).allowsHitTesting(false) }
    }

    func listeningSummaryPanel(_ tint: Color, highlight: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background {
                shape.fill(ListeningTheme.surface)
                    .overlay {
                        shape.fill(LinearGradient(colors: [tint.opacity(0.18), highlight.opacity(0.07), .clear],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
            }
            .overlay { shape.strokeBorder(tint.opacity(0.25)).allowsHitTesting(false) }
    }

    @ViewBuilder
    func listeningBarBackground(for placement: ToolbarPlacement) -> some View {
        // iOS 26 的导航由系统渲染，覆盖背景会压掉液态玻璃。
        if #available(iOS 26, *) {
            self
        } else {
            toolbarBackground(ListeningTheme.surface, for: placement)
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

struct ListeningLanguagePicker: View {
    let title: String
    @Binding var selection: String

    private var selectedName: String {
        L10n.languages.first { $0.code == selection }?.label ?? selection
    }

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(L10n.languages, id: \.code) { language in
                    Text(language.label).tag(language.code)
                }
            }
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(title)
                    Spacer(minLength: 12)
                    languageValue
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                    languageValue
                }
            }
            .foregroundStyle(ListeningTheme.text)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
        .accessibilityValue(selectedName)
    }

    private var languageValue: some View {
        HStack(spacing: 6) {
            Text(selectedName)
            Image(systemName: "chevron.up.chevron.down")
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(ListeningTheme.accent)
    }
}

private struct ListeningActionStyle: ViewModifier {
    let prominent: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if #available(iOS 26, *), !reduceTransparency {
            if prominent {
                content.buttonStyle(.glassProminent)
            } else {
                content.buttonStyle(.glass)
            }
        } else if prominent {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

struct ListeningPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.78 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct ListeningSummary: View {
    let title: String
    let seconds: Double
    let detail: String?
    var tint = ListeningTheme.text
    @ScaledMetric(relativeTo: .largeTitle) private var figureSize: CGFloat = 49
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                ForEach(Fmt.durationParts(seconds), id: \.unit) { part in
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(part.value, format: .number)
                            .font(.system(size: figureSize, weight: .semibold, design: .rounded))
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
        .padding(.vertical, 6)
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
                let color = hour < 12 ? tint : highlight
                Capsule()
                    .fill(color.opacity(0.19 + 0.72 * fraction))
                    .frame(maxWidth: .infinity)
                    .frame(height: appeared || reduceMotion ? 3 + 21 * CGFloat(fraction) : 3)
            }
        }
        .frame(height: 24)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.42), value: appeared)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: buckets)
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
    @ScaledMetric(relativeTo: .largeTitle) private var durationSize: CGFloat = 39

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.subheadline.weight(.semibold))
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
                    .font(.system(size: 29, weight: .medium))
                    .foregroundStyle(ListeningTheme.accent)
                    .frame(width: 58, height: 58)
                    .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 14))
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
        let count = typeSize.isAccessibilitySize ? 1 : 3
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
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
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
                .frame(width: 47, height: 47)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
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

    var body: some View {
        let maximum = max(data.map(\.seconds).max() ?? 0, 1)
        HStack(alignment: .top, spacing: 4) {
            ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 6) {
                    Capsule()
                        .fill(item.seconds > 0 ? ListeningTheme.accent : ListeningTheme.border)
                        .frame(height: max(2, height * CGFloat(item.seconds / maximum)))
                        .frame(height: height, alignment: .bottom)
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
    }
}
