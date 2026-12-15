// 「个人」标签页：资料卡片、数据来源、外观性能、更新检查与隐私声明入口。

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: Preferences
    @EnvironmentObject private var releaseHistory: AppReleaseHistory
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @ObservedObject private var logger = DiagnosticsLogger.shared
    @ObservedObject private var cloudAI = CloudAISettingsStore.shared
    @Binding var requestingPermissions: Bool
    @Binding var showDataSource: Bool
    let source: ReportSource
    let importError: String?
    @State private var updateOutcome: UpdateCheckOutcome?
    @State private var checkingUpdate = false
    @AppStorage(DisplayInsetsPreferences.autoKey) private var autoInsets = true
    @AppStorage(DisplayInsetsPreferences.topKey) private var manualInsetTop = 0.0
    @AppStorage(DisplayInsetsPreferences.bottomKey) private var manualInsetBottom = 0.0
    @AppStorage(DisplayInsetsPreferences.sideKey) private var manualInsetSide = 0.0
    @AppStorage(DisplayInsetsPreferences.cornerKey) private var manualInsetCorner = 0.0

    private var displayInsetsSummary: String {
        DisplayInsetsPreferences.summaryLabel(
            auto: autoInsets, top: manualInsetTop, bottom: manualInsetBottom, side: manualInsetSide, corner: manualInsetCorner
        )
    }

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("个人"))
            ProfileEditor()
            VStack(alignment: .leading, spacing: 0) {
                Button { showDataSource = true } label: {
                    rowLabel("数据来源", symbol: "heart.text.square", tint: ListeningTheme.mint,
                             detail: importError ?? source.title)
                }
                .buttonStyle(ListeningPressStyle())
                ListeningSettingsDivider()
                navigationRow("权限管理", symbol: "hand.raised", tint: ListeningTheme.blue) {
                    PermissionSettingsView(requestingPermissions: $requestingPermissions)
                }
                ListeningSettingsDivider()
                navigationRow("应用锁", symbol: "lock.shield", tint: ListeningTheme.mint) { AppLockSettings() }
                ListeningSettingsDivider()
                navigationRow("自定义云端 AI", symbol: "sparkles", tint: ListeningTheme.rose,
                              detail: cloudAI.config.isReady
                                ? cloudAI.config.trimmedModel
                                : L10n.text("仅本机离线")) {
                    CloudAISettingsView()
                }
                ListeningSettingsDivider()
                navigationRow("设置备份", symbol: "icloud", tint: ListeningTheme.blue) { SettingsBackupView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 0) {
                ListeningSettingsRow {
                    Toggle(isOn: Binding(
                        get: { preferences.dailyLimit > 0 },
                        set: { preferences.dailyLimit = $0 ? 60 : 0 }
                    )) {
                        settingsHeading(L10n.text("每日时长目标"), symbol: "target", tint: ListeningTheme.amber)
                    }
                    .tint(ListeningTheme.accent)
                }
                if preferences.dailyLimit > 0 {
                    ListeningSettingsDivider()
                    ListeningSettingsRow {
                        Stepper(Fmt.hm(Double(preferences.dailyLimit) * 60),
                                value: $preferences.dailyLimit, in: 15...1440, step: 15)
                    }
                }
                ListeningSettingsDivider()
                navigationRow("每日聆听总结", symbol: "bell", tint: ListeningTheme.rose) { ListeningReminderView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 0) {
                settingsHeading(L10n.text("外观、动效与性能"), symbol: "paintpalette", tint: ListeningTheme.rose)
                    .padding(.bottom, 10)
                ListeningSettingsDivider()
                ListeningThemePicker(title: L10n.text("主题配色"), selection: $preferences.theme)
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("外观"),
                    selection: $preferences.appearanceMode,
                    options: AppearanceMode.allCases
                ) { $0.title }
                ListeningSettingsDivider()
                ListeningSettingsRow {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(L10n.text("液态玻璃通透度"))
                                .foregroundStyle(ListeningTheme.text)
                            Spacer()
                            Text("\(Int((preferences.cardTransparency * 100).rounded()))%")
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(ListeningTheme.accent)
                        }
                        Slider(value: $preferences.cardTransparency, in: 0...1, step: 0.05)
                            .tint(ListeningTheme.accent)
                        HStack(spacing: 8) {
                            ForEach([("凝实", 0.15), ("均衡", 0.35), ("通透", 0.85)], id: \.0) { label, value in
                                let selected = abs(preferences.cardTransparency - value) < 0.03
                                Button(L10n.text(label)) {
                                    preferences.cardTransparency = value
                                }
                                .buttonStyle(.plain)
                                .font(.caption.weight(selected ? .semibold : .medium))
                                .foregroundStyle(selected ? .white : ListeningTheme.text)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    selected ? AnyShapeStyle(ListeningTheme.accent) : AnyShapeStyle(ListeningTheme.surface.opacity(0.65)),
                                    in: Capsule()
                                )
                            }
                        }
                    }
                }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("界面风格"),
                    selection: $preferences.uiStyle,
                    options: UIStyleMode.allCases
                ) { $0.title }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("桌面小组件风格"),
                    selection: $preferences.widgetStyle,
                    options: WidgetStyleChoice.allCases,
                    infoTitle: L10n.text("为什么和系统「电池」小组件看起来不同？"),
                    infoMessage: L10n.text("这里的磨砂样式由 App 绘制。「全透明」只移除 App 底色，能否透出壁纸取决于 iOS 主屏幕自定义「透明」外观。")
                ) { $0.title }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("耳机电量样式"),
                    selection: $preferences.batteryStyle,
                    options: BatteryDisplayStyle.allCases
                ) { $0.title }
                ListeningSettingsDivider()
                if !preferences.minimalEffects {
                    ListeningGlassMenuPicker(
                        title: L10n.text("首页动效"),
                        selection: $preferences.homeMotion,
                        options: HomeMotionStyle.allCases
                    ) { $0.title }
                    ListeningSettingsDivider()
                }
                ListeningLanguagePicker(title: L10n.text("语言"), selection: $preferences.language)
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("开启高刷新率"),
                    subtitle: L10n.format("最高支持 %lld Hz，关闭将限制为 60 Hz 以节省电量", Int64(DisplayFrameRateController.deviceMaxHz)),
                    isOn: $preferences.highRefreshRateEnabled
                )
                if preferences.highRefreshRateEnabled {
                    ListeningSettingsDivider()
                    ListeningGlassMenuPicker(
                        title: L10n.text("目标帧率"),
                        selection: $preferences.preferredRefreshRate,
                        options: DisplayFrameRate.availableOptions(maxHz: DisplayFrameRateController.deviceMaxHz)
                    ) { $0.title }
                }
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("关闭所有的花里胡哨"),
                    subtitle: L10n.text("关闭动态声波、粒子星环、雪花与模糊以大幅降低发热耗电"),
                    isOn: $preferences.minimalEffects
                )
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("LED 点阵主时钟数字"),
                    isOn: $preferences.usesMatrixClock
                )
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("统计页显示降噪评估卡片"),
                    isOn: $preferences.showNoiseReductionCard
                )
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("未佩戴耳机时自动隐藏实时卡片"),
                    isOn: $preferences.autoHideLiveWearing
                )
                ListeningSettingsDivider()
                navigationRow("异形屏与边距", symbol: "rectangle.dashed", tint: ListeningTheme.blue, detail: displayInsetsSummary) {
                    DisplayInsetsSettingsView()
                }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 0) {
                navigationRow("背景与图标（134 款）", symbol: "photo.on.rectangle", tint: ListeningTheme.rose) { AppearanceOptions() }
                ListeningSettingsDivider()
                navigationRow("整理概览", symbol: "rectangle.3.group", tint: ListeningTheme.amber) { DailyLayoutView() }
                ListeningSettingsDivider()
                navigationRow("整理统计卡片", symbol: "chart.bar.doc.horizontal", tint: ListeningTheme.blue) { StatsLayoutView() }
                ListeningSettingsDivider()
                navigationRow("小组件预览", symbol: "rectangle.grid.1x2", tint: ListeningTheme.mint) { WidgetPreviewView() }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    settingsHeading("PodsStats", symbol: "waveform", tint: ListeningTheme.blue)
                    HStack(spacing: 10) {
                        if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                            Text(L10n.format("版本 %@", version))
                        }
                        Label(L10n.text("统计在设备上完成"), systemImage: "lock.shield")
                    }
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
                }
                .padding(.bottom, 10)
                ListeningSettingsDivider()
                navigationRow("诊断与调试日志", symbol: "stethoscope", tint: ListeningTheme.mint,
                              detail: "\(DiagnosticsLogger.thermalLabel(logger.thermalState)) · \(logger.entries.count) 条") {
                    DiagnosticsView()
                }
                ListeningSettingsDivider()
                navigationRow("意见反馈", symbol: "bubble.left", tint: ListeningTheme.mint) { FeedbackView() }
                ListeningSettingsDivider()
                Button {
                    guard !checkingUpdate else { return }
                    checkingUpdate = true
                    Task {
                        let outcome = await releaseHistory.checkForUpdatesManually(language: preferences.resolvedLanguage)
                        checkingUpdate = false
                        updateOutcome = outcome
                    }
                } label: {
                    ListeningSettingsRow {
                        HStack(spacing: 12) {
                            settingsIcon("arrow.down.circle", tint: releaseHistory.available != nil ? ListeningTheme.rose : ListeningTheme.mint)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.text("检查更新"))
                                    .foregroundStyle(ListeningTheme.text)
                                Text(updateDetailText)
                                    .font(.caption)
                                    .foregroundStyle(releaseHistory.available != nil ? ListeningTheme.rose : ListeningTheme.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if checkingUpdate {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "chevron.forward")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(ListeningTheme.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                }
                .buttonStyle(ListeningPressStyle())
                .disabled(checkingUpdate)
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("进入 App 自动检查更新"),
                    subtitle: L10n.text("开启后每次启动 App 自动检查是否有新版本可用"),
                    isOn: $preferences.autoCheckUpdates
                )
                ListeningSettingsDivider()
                navigationRow("更新日志", symbol: "clock.arrow.circlepath", tint: ListeningTheme.amber,
                              detail: "v\(releaseHistory.installedVersion)") {
                    AppReleaseHistoryView()
                }
                ListeningSettingsDivider()
                navigationRow("隐私声明", symbol: "hand.raised.square", tint: ListeningTheme.mint) { PrivacyPolicyView() }
                ListeningSettingsDivider()
                navigationRow("开源许可与声明", symbol: "doc.text.magnifyingglass", tint: ListeningTheme.blue) { LicensesView() }
            }
            .listeningPanel()
        }
        .alert(updateAlertTitle, isPresented: Binding(
            get: { updateOutcome != nil },
            set: { if !$0 { updateOutcome = nil } }
        )) {
            if case .updateAvailable(let version, _, _, let page, _) = updateOutcome {
                Button(L10n.text("前往下载")) {
                    Task {
                        let target = await releaseHistory.resolveDownloadURL(forVersion: version, fallbackPage: page)
                        openURL(target)
                    }
                }
            }
            Button(L10n.text("好"), role: .cancel) { updateOutcome = nil }
        } message: {
            Text(updateAlertMessage)
        }
    }

    private var updateDetailText: String {
        if checkingUpdate { return L10n.text("正在检查更新…") }
        if let latest = releaseHistory.available {
            return L10n.format("发现新版本 v%@", latest.version)
        }
        return L10n.format("当前 v%@ · 点击检查", releaseHistory.installedVersion)
    }

    private var updateAlertTitle: String {
        switch updateOutcome {
        case .updateAvailable(let version, _, _, _, _):
            return L10n.format("发现新版本 v%@", version)
        case .upToDate:
            return L10n.text("已是最新版本")
        case .failed, .none:
            return L10n.text("检查更新失败")
        }
    }

    private var updateAlertMessage: String {
        switch updateOutcome {
        case .updateAvailable(_, let title, let summary, _, let source):
            let head = "\(title)（\(source.badgeText)）"
            return summary.isEmpty ? head : "\(head)\n\n\(summary)"
        case .upToDate(let version, let source):
            return L10n.format("当前 PodsStats v%@ 已是最新版本（%@）。", version, source.badgeText)
        case .failed, .none:
            return L10n.text("未能连接更新服务器与 GitHub，请稍后重试或前往更新日志查看。")
        }
    }

    private func settingsIcon(_ symbol: String, tint: Color) -> some View {
        let isRegular = horizontalSize == .regular
        let boxSize: CGFloat = isRegular ? 38 : 32
        return Image(systemName: symbol)
            .font(.system(size: isRegular ? 18 : 16, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: boxSize, height: boxSize)
            .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: isRegular ? 10 : 8))
            .accessibilityHidden(true)
    }

    private func settingsHeading(_ title: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            settingsIcon(symbol, tint: tint)
            Text(title).listeningSectionHeading()
        }
    }

    private func navigationRow<Destination: View>(_ title: String, symbol: String, tint: Color,
                                                  detail: String? = nil,
                                                  @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination().toolbar(.visible, for: .navigationBar)
        } label: {
            rowLabel(title, symbol: symbol, tint: tint, detail: detail)
        }
        .buttonStyle(ListeningPressStyle())
    }

    private func rowLabel(_ title: String, symbol: String, tint: Color, detail: String? = nil) -> some View {
        ListeningSettingsRow {
            HStack(spacing: 12) {
                settingsIcon(symbol, tint: tint)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.text(title))
                        .foregroundStyle(ListeningTheme.text)
                    if let detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
    }
}
