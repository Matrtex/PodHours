import SwiftUI
import UniformTypeIdentifiers

@main
struct PodsStatsPlatformApp: App {
    @StateObject private var library = PlatformLibrary()
    @StateObject private var releaseHistory = AppReleaseHistory()
    @StateObject private var appLock = AppLock()
    @AppStorage(L10n.languageKey) private var language = L10n.language
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true

    init() {
        WinterPreferences.migrateIfNeeded()
    }

    var body: some Scene {
        WindowGroup("PodsStats") {
            let _ = autoHolidayTheme
            let activeTheme = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
            AppLockGate(lock: appLock) {
                PlatformWorkspace(library: library, language: $language)
                    .environmentObject(releaseHistory)
                    .task {
                        await library.restore()
                        await releaseHistory.refresh()
                    }
            }
            .environment(\.locale, Locale(identifier: language))
            .environment(\.layoutDirection, L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight)
            .preferredColorScheme(activeTheme.scheme)
        }
        .defaultSize(width: 1060, height: 740)
    }
}

private struct PlatformWorkspace: View {
    @ObservedObject var library: PlatformLibrary
    @Binding var language: String
    @State private var selection: String? = ""
    @State private var isImporting = false
    @State private var confirmRemoval = false
    @State private var sheet: WorkspaceSheet?
    private enum WorkspaceSheet: String, Identifiable {
        case directory, output, tools, lock, appearance, language, feedback, changelog
        var id: Self { self }
    }
    @State private var editingDevice: DeviceStats?
    @AppStorage("preferences.platformHeadphoneModels") private var savedModels = Data()

    private var overrides: [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: savedModels)) ?? [:]
    }

    private func product(for device: DeviceStats, override: String?) -> HeadphoneCatalog.Product? {
        if let override { return HeadphoneCatalog.product(for: override) }
        return HeadphoneCatalog.product(for: device.model) ?? HeadphoneCatalog.product(for: device.displayName)
    }

    var body: some View {
        let models = overrides
        NavigationSplitView {
            List(selection: $selection) {
                NavigationLink(value: "") {
                    Label(L10n.text("全部耳机"), systemImage: "chart.bar.xaxis")
                }
                if let devices = library.data?.stats.devices, !devices.isEmpty {
                    Section(L10n.text("设备")) {
                        ForEach(devices) { device in
                            NavigationLink(value: device.id) {
                                Label(device.displayName,
                                      systemImage: product(for: device, override: models[device.id])?.symbol ?? "headphones")
                                    .lineLimit(nil)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                }
            }
            .navigationTitle("PodsStats")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 176, ideal: 218, max: 290)
            #endif
        } detail: {
            Group {
                if let data = library.data {
                    let device = data.stats.devices.first { $0.id == selection } ?? data.stats.combined
                    PlatformReportView(device: device, anchor: data.anchor, modelOverride: models[device.id],
                                       product: product(for: device, override: models[device.id]))
                        .id(data.id)
                } else if library.busy {
                    ProgressView(L10n.text("正在读取健康数据…"))
                } else {
                    ContentUnavailableView {
                        Label(L10n.text("暂无耳机聆听记录"), systemImage: "headphones")
                    } description: {
                        EmptyView()
                    } actions: {
                        Button(L10n.text("导入健康 ZIP 或 XML")) { isImporting = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Button { sheet = .output } label: {
                            Label(L10n.text("当前音频输出"), systemImage: "speaker.wave.2")
                        }
                        Button { sheet = .tools } label: {
                            Label(L10n.text("耳机工具"), systemImage: "headphones")
                        }
                        Button { sheet = .directory } label: {
                            Label(L10n.text("音频设备目录"), systemImage: "books.vertical")
                        }
                        if let device = library.data?.stats.devices.first(where: { $0.id == selection }) {
                            Divider()
                            Button { editingDevice = device } label: {
                                Label(L10n.text("校正型号"), systemImage: "slider.horizontal.3")
                            }
                        }
                    } label: {
                        Label(L10n.text("设备"), systemImage: "headphones")
                    }
                    .help(L10n.text("设备"))
                    Menu {
                        Button { sheet = .appearance } label: {
                            Label(L10n.text("主题"), systemImage: "paintpalette")
                        }
                        Button { sheet = .language } label: {
                            Label(L10n.text("语言"), systemImage: "globe")
                        }
                        Button { sheet = .lock } label: {
                            Label(L10n.text("应用锁"), systemImage: "lock.shield")
                        }
                        Divider()
                        Button { sheet = .changelog } label: {
                            Label(L10n.text("更新日志"), systemImage: "clock.arrow.circlepath")
                        }
                        Button { sheet = .feedback } label: {
                            Label(L10n.text("意见反馈"), systemImage: "bubble.left")
                        }
                    } label: {
                        Label(L10n.text("设置"), systemImage: "gearshape")
                    }
                    .help(L10n.text("设置"))
                    Button { isImporting = true } label: {
                        Label(L10n.text("导入健康 ZIP 或 XML"), systemImage: "square.and.arrow.down")
                    }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(library.busy)

                    #if os(visionOS)
                    Button { Task { await library.readHealth() } } label: {
                        Label(L10n.text("Apple 健康"), systemImage: "heart.text.square")
                    }
                    .disabled(library.busy)
                    if library.hasImport && !library.showsImport {
                        Button { library.showsImport = true } label: {
                            Label(L10n.text("已导入文件"), systemImage: "doc")
                        }
                        .disabled(library.busy)
                    }
                    #endif

                    if library.hasImport {
                        Button(role: .destructive) { confirmRemoval = true } label: {
                            Label(L10n.text("移除导入记录"), systemImage: "trash")
                        }
                        .disabled(library.busy)
                    }
                }
            }
        }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .directory: HeadphoneDirectoryView()
            case .output: AudioOutputView()
            case .language:
                SearchableLanguagePickerView(selection: $language)
                    #if os(macOS)
                    .frame(minWidth: 360, minHeight: 420)
                    #endif
            case .lock, .tools, .appearance, .feedback, .changelog:
                NavigationStack {
                    Group {
                        switch destination {
                        case .tools: HeadphoneChecksView()
                        case .appearance: PlatformAppearanceControl().navigationTitle(L10n.text("主题"))
                        case .feedback: PlatformFeedbackView().navigationTitle(L10n.text("意见反馈"))
                        case .changelog: PlatformReleaseHistoryView(language: language).navigationTitle(L10n.text("更新日志"))
                        default: AppLockSettings()
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.text("关闭")) { sheet = nil }
                        }
                    }
                }
                #if os(macOS)
                .frame(
                    minWidth: destination == .changelog ? 500 : 420,
                    minHeight: destination == .changelog ? 540 : (destination == .feedback ? 460 : 380)
                )
                #endif
            }
        }
        .sheet(item: $editingDevice) { device in
            HeadphoneDirectoryView(modelOverride: models[device.id]) { model in
                var updated = overrides
                updated[device.id] = model.isEmpty ? nil : model
                if let encoded = try? JSONEncoder().encode(updated) { savedModels = encoded }
                editingDevice = nil
            }
        }
        .onChange(of: library.data?.id) { _, _ in
            if let selection, !selection.isEmpty, library.data?.stats.devices.contains(where: { $0.id == selection }) != true {
                self.selection = ""
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.zip, .xml], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                Task { await library.importFile(url) }
            case .failure(let error):
                library.error = error.localizedDescription
            }
        }
        .confirmationDialog(L10n.text("移除导入记录"), isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button(L10n.text("移除导入记录"), role: .destructive) { Task { await library.clearImport() } }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .alert(L10n.text("健康数据读取失败"), isPresented: Binding(
            get: { library.error != nil },
            set: { if !$0 { library.error = nil } }
        )) {
            Button(L10n.text("关闭")) { library.error = nil }
        } message: {
            Text(library.error ?? "")
        }
    }
}

private struct PlatformAppearanceControl: View {
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @AppStorage(WinterPreferences.snowfallKey) private var winterSnowfall = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.snowCapKey) private var winterSnowCap = WinterPreferences.defaultEnabled
    @State private var showsThemePicker = false
    @State private var winterExpanded = false

    private var activeTheme: ThemeChoice { ThemeChoice(rawValue: themeRaw) ?? .system }
    private var effectiveTheme: ThemeChoice {
        let _ = autoHolidayTheme
        return activeTheme.resolvedEffective
    }
    private var allWinterEnabled: Bool { winterSnowfall && winterFrost && winterSnowCap }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { showsThemePicker = true } label: {
                HStack(spacing: 10) {
                    let displayTheme = effectiveTheme
                    let colors = displayTheme.previewColors
                    Group {
                        if displayTheme.isFestival {
                            Circle().fill(AngularGradient(
                                colors: [colors.0, colors.1, displayTheme.festivalSecondaryGlow, colors.0],
                                center: .center
                            ))
                        } else {
                            Circle().fill(LinearGradient(colors: [colors.0, colors.1],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                        }
                    }
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                    Text(displayTheme.title)
                    Spacer()
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("主题"))
            .accessibilityValue(effectiveTheme.title)

            Divider()

            DisclosureGroup(isExpanded: $winterExpanded) {
                VStack(alignment: .leading, spacing: 8) {
                    Toggle(L10n.text("雪花飘落"), isOn: $winterSnowfall)
                    Toggle(L10n.text("边缘结冰"), isOn: $winterFrost)
                    Toggle(L10n.text("顶部积雪"), isOn: $winterSnowCap)
                }
                .padding(.top, 6)
            } label: {
                HStack {
                    Text(L10n.text("冬季特效")).font(.subheadline.weight(.semibold))
                    Spacer()
                    Button(L10n.text(allWinterEnabled ? "全部关闭" : "全部开启")) {
                        let enable = !allWinterEnabled
                        winterSnowfall = enable
                        winterFrost = enable
                        winterSnowCap = enable
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }
            }
        }
        .padding(16)
        .frame(width: 260)
        .sheet(isPresented: $showsThemePicker) {
            SearchableThemePickerView(selection: Binding(
                get: { activeTheme },
                set: { themeRaw = $0.rawValue }
            ))
            #if os(macOS)
            .frame(minWidth: 360, minHeight: 440)
            #endif
        }
    }
}

private struct PlatformFeedbackView: View {
    @Environment(\.openURL) private var openURL
    @State private var category: FeedbackCategory = .bug
    @State private var subject = ""
    @State private var detail = ""
    @State private var copiedFeedback = false

    private var environmentText: String {
        FeedbackHelper.environmentSummary()
    }

    private var issueURL: URL {
        FeedbackHelper.buildIssueURL(
            category: category,
            subject: subject,
            detail: detail,
            environment: environmentText
        )
    }

    var body: some View {
        Form {
            Section(L10n.text("当前运行环境")) {
                Text(environmentText)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Section(L10n.text("问题描述与建议")) {
                Picker(L10n.text("反馈类型"), selection: $category) {
                    ForEach(FeedbackCategory.allCases) { item in
                        Text(item.localizedTitle).tag(item)
                    }
                }
                TextField(L10n.text("一句话概括遇到的问题或建议"), text: $subject)
                TextField(
                    L10n.text("描述复现步骤、现象或想添加的耳机型号；请勿附带原始健康导出包或参榜凭据。"),
                    text: $detail,
                    axis: .vertical
                )
                .lineLimit(4...8)
            }
            Section {
                HStack(spacing: 10) {
                    Button {
                        openURL(FeedbackHelper.issueBrowseURL)
                    } label: {
                        Label(L10n.text("浏览已有 Issue"), systemImage: "list.bullet")
                    }
                    Spacer()
                    Button {
                        let text = FeedbackHelper.buildMarkdownCopy(
                            category: category,
                            subject: subject,
                            detail: detail,
                            environment: environmentText
                        )
                        FeedbackHelper.copyToClipboard(text)
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedFeedback = false }
                    } label: {
                        Label(
                            L10n.text(copiedFeedback ? "已复制反馈内容" : "复制反馈模板"),
                            systemImage: copiedFeedback ? "checkmark" : "doc.on.doc"
                        )
                    }
                    Button {
                        openURL(issueURL)
                    } label: {
                        Label(L10n.text("在 GitHub 提交反馈"), systemImage: "arrow.up.right")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct PlatformReleaseHistoryView: View {
    @EnvironmentObject private var history: AppReleaseHistory
    @Environment(\.openURL) private var openURL
    let language: String

    @State private var query = ""
    @State private var majorOnly = false
    @State private var copiedId: String?

    private var entries: [ChangelogItem] {
        history.mergedEntries(language: language, majorOnly: majorOnly, query: query)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("当前安装版本"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("PodsStats v\(history.installedVersion)")
                        .font(.headline.monospacedDigit())
                }
                Spacer()
                if let available = history.available {
                    Link(destination: available.page) {
                        Label(L10n.format("新版本 %@ 可用", available.version), systemImage: "arrow.down.circle")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                }
                Button {
                    Task { await history.refresh(force: true) }
                } label: {
                    if history.loading {
                        ProgressView().controlSize(.small)
                    } else {
                        Label(L10n.text("检查更新"), systemImage: "arrow.clockwise")
                    }
                }
                .disabled(history.loading)
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(L10n.text("搜索版本号或更新内容"), text: $query)
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))

                Picker(L10n.text("版本筛选"), selection: $majorOnly) {
                    Text(L10n.text("全部版本")).tag(false)
                    Text(L10n.text("大版本更新")).tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 210)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if entries.isEmpty {
                        Text(L10n.text("未找到匹配的更新记录。"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 32)
                    } else {
                        ForEach(entries) { entry in
                            releaseCard(entry)
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            HStack {
                if history.failed {
                    Label(L10n.text("未能联网获取 GitHub 发行版，当前显示随包内置的更新日志。"), systemImage: "wifi.slash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    openURL(ReleaseHistoryDefaults.releaseNotesPage)
                } label: {
                    Label(L10n.text("查看完整发行说明"), systemImage: "doc.plaintext")
                }
                Button {
                    openURL(ReleaseHistoryDefaults.releasesPage)
                } label: {
                    Label("GitHub Releases", systemImage: "arrow.up.right")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .task { await history.refresh() }
    }

    private func releaseCard(_ entry: ChangelogItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("v\(entry.version)")
                    .font(.headline.monospacedDigit())
                Text(L10n.text(entry.isCurrent ? "当前版本" : (entry.isMajor ? "大版本" : "维护修复")))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .foregroundStyle(entry.isCurrent ? Color.accentColor : Color.secondary)
                    .background((entry.isCurrent ? Color.accentColor : Color.secondary).opacity(0.15), in: Capsule())
                Spacer()
                if let date = entry.published {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(entry.stage)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Text(entry.title)
                .font(.subheadline.weight(.semibold))
            ForEach(Array(entry.bullets.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(Color.accentColor)
                    Text(line)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            HStack {
                Button {
                    let text = "PodsStats v\(entry.version)\n\(entry.title)\n" + entry.bullets.map { "- \($0)" }.joined(separator: "\n")
                    FeedbackHelper.copyToClipboard(text)
                    copiedId = entry.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        if copiedId == entry.id { copiedId = nil }
                    }
                } label: {
                    Label(L10n.text(copiedId == entry.id ? "已复制更新摘要" : "复制更新摘要"),
                          systemImage: copiedId == entry.id ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                Spacer()
                Link(destination: entry.page) {
                    Label(L10n.text("在 GitHub 查看版本记录"), systemImage: "arrow.up.right")
                        .font(.caption)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(entry.isCurrent ? Color.accentColor.opacity(0.45) : Color.secondary.opacity(0.16), lineWidth: 1)
        )
    }
}
