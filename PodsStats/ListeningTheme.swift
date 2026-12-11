import SwiftUI
import UIKit

enum ListeningTheme {
    private static var lavender: Bool { UserDefaults.standard.string(forKey: "preferences.theme") == ThemeChoice.lavender.rawValue }
    static var background: Color { lavender ? Color(red: 0.965, green: 0.945, blue: 0.98) : Color("LaunchBackground") }
    static let surface = adaptive(0xffffff, 0x1c2028)
    static let border = adaptive(0xdee3eb, 0x343a46)
    static let text = adaptive(0x17212e, 0xffffff)
    static let secondary = adaptive(0x576376, 0xbac4d4)
    static var accent: Color { lavender ? Color(red: 0.39, green: 0.24, blue: 0.68) : adaptive(0x2454d6, 0x86aaff) }
    static var accentFill: Color { accent.opacity(0.13) }
    static var calendarHigh: Color { lavender ? Color(red: 0.46, green: 0.30, blue: 0.69) : adaptive(0x3d66d1, 0x668be0) }
    static let warning = adaptive(0xa34512, 0xffb889)

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { trait in
            let color = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((color >> 16) & 255) / 255,
                           green: CGFloat((color >> 8) & 255) / 255,
                           blue: CGFloat(color & 255) / 255, alpha: 1)
        })
    }
}

struct ListeningPage<Content: View>: View {
    var onRefresh: (() async -> Void)? = nil
    @ViewBuilder let content: () -> Content

    private var scroller: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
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
            // 只延伸背景，滚动内容仍遵循状态栏、刘海和底部安全区。
            ListeningTheme.background.ignoresSafeArea()
        }
    }
}

struct ListeningHeading: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(.subheadline).foregroundStyle(ListeningTheme.secondary)
            }
        }
        .padding(.bottom, 2)
    }
}

extension View {
    func listeningPanel(padding: CGFloat = 16) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(ListeningTheme.surface, in: shape)
            .overlay { shape.strokeBorder(ListeningTheme.border).allowsHitTesting(false) }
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

    @ViewBuilder
    func listeningActionStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else if prominent {
            buttonStyle(.borderedProminent)
        } else {
            buttonStyle(.bordered)
        }
    }
}

struct ListeningSummary: View {
    let title: String
    let seconds: Double
    let detail: String?
    @ScaledMetric(relativeTo: .largeTitle) private var figureSize: CGFloat = 49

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
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(ListeningTheme.accent)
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

    var body: some View {
        let maximum = max(data.map(\.seconds).max() ?? 0, 1)
        HStack(alignment: .top, spacing: 4) {
            ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(item.seconds > 0 ? ListeningTheme.accent : ListeningTheme.border)
                        .frame(height: max(2, height * CGFloat(item.seconds / maximum)))
                        .frame(height: height, alignment: .bottom)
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
