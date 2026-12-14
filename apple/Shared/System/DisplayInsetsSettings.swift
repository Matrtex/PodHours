import SwiftUI

/// 全 Apple 端通用异形屏安全边距预设（适配刘海、灵动岛、macOS 全屏刘海与 Apple Watch 大圆角）。
enum DisplayInsetPreset: String, CaseIterable, Identifiable {
    case standard
    case cutout
    case deepCorners
    case compact

    var id: Self { self }

    var title: String {
        switch self {
        case .standard: return L10n.text("标准")
        case .cutout: return L10n.text("挖孔加宽")
        case .deepCorners: return L10n.text("大 R 角 / 曲面")
        case .compact: return L10n.text("紧凑贴边")
        }
    }

    var config: (auto: Bool, top: Double, bottom: Double, side: Double, corner: Double) {
        switch self {
        case .standard: return (true, 0, 0, 0, 0)
        case .cutout: return (true, 12, 4, 12, 8)
        case .deepCorners: return (true, 6, 10, 14, 16)
        case .compact: return (false, 0, 0, 0, 0)
        }
    }
}

/// 异形屏与屏幕边距用户偏好的共享键及跨端一致的内边距解析器。
enum DisplayInsetsPreferences {
    static let autoKey = "preferences.displayInsetsAuto"
    static let topKey = "preferences.displayInsetTop"
    static let bottomKey = "preferences.displayInsetBottom"
    static let sideKey = "preferences.displayInsetSide"
    static let cornerKey = "preferences.displayInsetCorner"

    static func matchingPreset(auto: Bool, top: Double, bottom: Double, side: Double, corner: Double) -> DisplayInsetPreset? {
        DisplayInsetPreset.allCases.first { preset in
            let c = preset.config
            return c.auto == auto && Int(c.top) == Int(top) && Int(c.bottom) == Int(bottom)
                && Int(c.side) == Int(side) && Int(c.corner) == Int(corner)
        }
    }

    /// 结合系统报告的安全区与用户手动设定，输出最终内容四向留白。
    static func resolveContentPadding(
        baseHorizontal: CGFloat,
        baseTop: CGFloat,
        baseBottom: CGFloat,
        systemInsets: EdgeInsets,
        auto: Bool,
        top: Double,
        bottom: Double,
        side: Double,
        corner: Double
    ) -> EdgeInsets {
        let baseH = auto ? baseHorizontal : max(8, baseHorizontal - 6)
        let baseT = auto ? baseTop : max(6, baseTop - 6)
        let baseB = auto ? baseBottom : max(14, baseBottom - 8)

        // 横屏下若左右两侧出现较宽的系统传感器避让区（刘海/灵动岛），在自动模式下增加柔和 R 角安全退让
        let landscapeCutoutBoost: CGFloat = (auto && (systemInsets.leading > 20 || systemInsets.trailing > 20)) ? 8 : 0
        let cornerH = CGFloat(corner) * 0.55
        let cornerV = CGFloat(corner) * 0.45

        return EdgeInsets(
            top: baseT + CGFloat(top) + cornerV * 0.6,
            leading: baseH + CGFloat(side) + cornerH + landscapeCutoutBoost,
            bottom: baseB + CGFloat(bottom) + cornerV,
            trailing: baseH + CGFloat(side) + cornerH + landscapeCutoutBoost
        )
    }

    static func summaryLabel(auto: Bool, top: Double, bottom: Double, side: Double, corner: Double) -> String {
        if let preset = matchingPreset(auto: auto, top: top, bottom: bottom, side: side, corner: corner) {
            return preset.title
        }
        return auto ? L10n.text("自动+微调") : L10n.text("手动")
    }
}

#if !os(watchOS)
/// 异形屏与屏幕边距设置面板（含实时安全框模拟预览、自动开关、预设与四向微调滑块）。
struct DisplayInsetsSettingsView: View {
    @AppStorage(DisplayInsetsPreferences.autoKey) private var autoAdapt = true
    @AppStorage(DisplayInsetsPreferences.topKey) private var manualTop = 0.0
    @AppStorage(DisplayInsetsPreferences.bottomKey) private var manualBottom = 0.0
    @AppStorage(DisplayInsetsPreferences.sideKey) private var manualSide = 0.0
    @AppStorage(DisplayInsetsPreferences.cornerKey) private var manualCorner = 0.0
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var activePreset: DisplayInsetPreset? {
        DisplayInsetsPreferences.matchingPreset(
            auto: autoAdapt, top: manualTop, bottom: manualBottom, side: manualSide, corner: manualCorner
        )
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    previewStage(systemInsets: proxy.safeAreaInsets)
                    controlsPanel
                    slidersPanel
                }
                .padding(18)
                .frame(maxWidth: 680, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L10n.text("异形屏与边距"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
    }

    private func previewStage(systemInsets: EdgeInsets) -> some View {
        let previewOuterCorner = CGFloat(22 + manualCorner * 0.45)
        let innerTop = CGFloat(8 + (autoAdapt ? 10 : 4) + manualTop * 0.35 + manualCorner * 0.15)
        let innerBottom = CGFloat(8 + (autoAdapt ? 8 : 3) + manualBottom * 0.35 + manualCorner * 0.20)
        let innerSide = CGFloat(8 + manualSide * 0.40 + manualCorner * 0.25)

        return VStack(alignment: .leading, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: previewOuterCorner, style: .continuous)
                    .fill(colorScheme == .dark ? Color.black.opacity(0.42) : Color.secondary.opacity(0.10))
                    .overlay {
                        RoundedRectangle(cornerRadius: previewOuterCorner, style: .continuous)
                            .strokeBorder(Color.secondary.opacity(0.32), lineWidth: 1.5)
                    }

                // 顶部模拟刘海/灵动岛与底部手势指示条
                VStack {
                    Capsule()
                        .fill(Color.primary.opacity(0.75))
                        .frame(width: 54, height: 11)
                        .padding(.top, 7)
                    Spacer()
                    Capsule()
                        .fill(Color.primary.opacity(0.45))
                        .frame(width: 68, height: 3.5)
                        .padding(.bottom, 6)
                }
                .accessibilityHidden(true)

                // 实时安全框可视化指示区域
                RoundedRectangle(cornerRadius: max(8, previewOuterCorner - max(innerSide, innerBottom) * 0.65), style: .continuous)
                    .fill(Color.accentColor.opacity(0.12))
                    .overlay {
                        RoundedRectangle(cornerRadius: max(8, previewOuterCorner - max(innerSide, innerBottom) * 0.65), style: .continuous)
                            .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 1.8, dash: [6, 4]))
                    }
                    .overlay {
                        VStack(spacing: 4) {
                            Image(systemName: "viewfinder")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                            Text(DisplayInsetsPreferences.summaryLabel(
                                auto: autoAdapt, top: manualTop, bottom: manualBottom, side: manualSide, corner: manualCorner
                            ))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                        }
                    }
                    .padding(EdgeInsets(top: innerTop, leading: innerSide, bottom: innerBottom, trailing: innerSide))
                    .animation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.85), value: innerTop + innerBottom + innerSide)
            }
            .frame(height: 158)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.text("预览安全框"))

            Text(String(
                format: "%@: %d / %d / %d / %d pt",
                L10n.text("屏幕实测安全区"),
                Int(systemInsets.top.rounded()),
                Int(systemInsets.bottom.rounded()),
                Int(systemInsets.leading.rounded()),
                Int(systemInsets.trailing.rounded())
            ))
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var controlsPanel: some View {
        let columns = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return VStack(alignment: .leading, spacing: 12) {
            Toggle(L10n.text("自动适配刘海/挖孔/R角"), isOn: $autoAdapt)
                .tint(Color.accentColor)

            Divider()

            Text(L10n.text("异形屏适配预设"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(DisplayInsetPreset.allCases) { preset in
                    let isSelected = activePreset == preset
                    Button {
                        let c = preset.config
                        autoAdapt = c.auto
                        manualTop = c.top
                        manualBottom = c.bottom
                        manualSide = c.side
                        manualCorner = c.corner
                    } label: {
                        Text(preset.title)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(
                                isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1.2)
                            }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(isSelected ? Color.accentColor : .primary)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var slidersPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            sliderRow(title: L10n.text("顶部避让（刘海 / 挖孔）"), value: $manualTop, range: 0...44)
            Divider()
            sliderRow(title: L10n.text("底部避让（手势条）"), value: $manualBottom, range: 0...40)
            Divider()
            sliderRow(title: L10n.text("左右避让（横屏挖孔 / 曲面）"), value: $manualSide, range: 0...40)
            Divider()
            sliderRow(title: L10n.text("四角 R 角安全弧度"), value: $manualCorner, range: 0...28)
            Divider()
            HStack {
                Spacer()
                Button(L10n.text("恢复默认")) {
                    let c = DisplayInsetPreset.standard.config
                    autoAdapt = c.auto
                    manualTop = c.top
                    manualBottom = c.bottom
                    manualSide = c.side
                    manualCorner = c.corner
                }
                .buttonStyle(.bordered)
                .tint(Color.accentColor)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                Text("\(Int(value.wrappedValue)) pt")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.accentColor)
            }
            Slider(value: value, in: range, step: 2)
                .tint(Color.accentColor)
                .accessibilityLabel(title)
                .accessibilityValue("\(Int(value.wrappedValue)) pt")
        }
    }
}
#endif
