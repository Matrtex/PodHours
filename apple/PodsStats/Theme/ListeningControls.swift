import SwiftUI

// MARK: - 统一苹果液态玻璃操作按钮、选择器与统计组件

extension View {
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

/// 统一设置列表行容器：锁定标准最小行高（48pt）与均衡垂直内边距，使各类开关、菜单与跳转行对齐一致。
struct ListeningSettingsRow<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .padding(.vertical, 4)
    }
}

/// 统一设置行分隔线，与无间距 VStack 配合使用保证精确等距。
struct ListeningSettingsDivider: View {
    var body: some View {
        Divider().opacity(0.55)
    }
}

/// 统一设置开关行：统一行高与强调色，支持可选副标题说明。
struct ListeningSettingsToggle: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        ListeningSettingsRow {
            Toggle(isOn: $isOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(ListeningTheme.text)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                }
            }
            .tint(ListeningTheme.accent)
        }
    }
}

/// 统一右侧液态玻璃胶囊触发器外观（供菜单、主题、语言选择器共用）。
private struct ListeningPickerChipModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(ListeningTheme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minHeight: 34)
            .listeningGlassControl(tint: ListeningTheme.accent, selected: false, interactive: true)
    }
}

private extension View {
    func listeningPickerChip() -> some View {
        modifier(ListeningPickerChipModifier())
    }
}

/// 统一苹果液态玻璃胶囊菜单选择器（代替系统默认样式及参差横条，支持可选说明弹窗）。
struct ListeningGlassMenuPicker<Option: Hashable>: View {
    let title: String
    @Binding var selection: Option
    let options: [Option]
    var infoTitle: String? = nil
    var infoMessage: String? = nil
    var optionTitle: (Option) -> String
    @State private var showsInfo = false

    var body: some View {
        ListeningSettingsRow {
            HStack(spacing: 10) {
                if !title.isEmpty {
                    HStack(spacing: 6) {
                        Text(title)
                            .foregroundStyle(ListeningTheme.text)
                        if infoMessage != nil {
                            Button { showsInfo = true } label: {
                                Image(systemName: "info.circle")
                                    .font(.subheadline)
                                    .foregroundStyle(ListeningTheme.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(infoTitle ?? title)
                        }
                    }
                    Spacer(minLength: 8)
                }
                Menu {
                    ForEach(options, id: \.self) { option in
                        Button {
                            selection = option
                        } label: {
                            HStack {
                                Text(optionTitle(option))
                                if selection == option {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(optionTitle(selection))
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.semibold))
                    }
                    .listeningPickerChip()
                }
                .buttonStyle(ListeningPressStyle())
            }
        }
        .alert(infoTitle ?? title, isPresented: $showsInfo) {
            Button(L10n.text("关闭"), role: .cancel) {}
        } message: {
            if let infoMessage {
                Text(infoMessage)
            }
        }
    }
}

struct ListeningThemePicker: View {
    let title: String
    @Binding var selection: ThemeChoice
    @State private var showsPicker = false

    var body: some View {
        ListeningSettingsRow {
            Button { showsPicker = true } label: {
                HStack(spacing: 10) {
                    Text(title)
                        .foregroundStyle(ListeningTheme.text)
                    Spacer(minLength: 12)
                    HStack(spacing: 6) {
                        let effective = selection.resolvedEffective
                        let colors = effective.previewColors
                        Circle()
                            .fill(LinearGradient(colors: [colors.0, colors.1],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 14, height: 14)
                            .overlay { Circle().strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.7) }
                        Text(effective.title)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.semibold))
                    }
                    .listeningPickerChip()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(ListeningPressStyle())
        }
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
    var autoOption: LanguagePickerAutoOption = .system
    @State private var showsPicker = false

    private var selectedName: String {
        L10n.displayName(for: selection)
    }

    var body: some View {
        ListeningSettingsRow {
            Button { showsPicker = true } label: {
                HStack(spacing: 10) {
                    Text(title)
                        .foregroundStyle(ListeningTheme.text)
                        .layoutPriority(1)
                    Spacer(minLength: 12)
                    HStack(spacing: 6) {
                        Image(systemName: "globe")
                            .imageScale(.medium)
                        Text(selectedName)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.semibold))
                    }
                    .listeningPickerChip()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(ListeningPressStyle())
        }
        .sheet(isPresented: $showsPicker) {
            SearchableLanguagePickerView(selection: $selection, autoOption: autoOption)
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
    @Environment(\.horizontalSizeClass) private var horizontalSize

    func makeBody(configuration: Configuration) -> some View {
        let isDark = colorScheme == .dark
        let resolvedSize = horizontalSize == .regular ? max(size, min(44, size + 6)) : size
        configuration.label
            .font(.system(size: resolvedSize * 0.43, weight: .semibold))
            .foregroundStyle(prominent ? Color.white : ListeningTheme.text)
            .frame(width: resolvedSize, height: resolvedSize)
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
