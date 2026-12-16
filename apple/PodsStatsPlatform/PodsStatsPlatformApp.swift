import SwiftUI
import UniformTypeIdentifiers

@main
struct PodsStatsPlatformApp: App {
    @StateObject private var library = PlatformLibrary()
    @StateObject private var releaseHistory = AppReleaseHistory()
    @StateObject private var appLock = AppLock()
    @AppStorage(L10n.languageKey) private var language = L10n.systemLanguageCode
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true

    init() {
        WinterPreferences.migrateIfNeeded()
    }

    var body: some Scene {
        WindowGroup("PodsStats") {
            let _ = autoHolidayTheme
            let activeTheme = (ThemeChoice(rawValue: themeRaw) ?? .system).resolvedEffective
            let resolvedLanguage = L10n.resolvedLanguage(language)
            AppLockGate(lock: appLock, allowWorkspaceScopeLock: true) {
                PlatformWorkspace(library: library, language: $language)
                    .environmentObject(releaseHistory)
                    .task {
                        await library.restore()
                        await releaseHistory.refreshIfAutoEnabled()
                    }
            }
            .environment(\.locale, Locale(identifier: resolvedLanguage))
            .environment(\.layoutDirection, L10n.isRightToLeft(resolvedLanguage) ? .rightToLeft : .leftToRight)
            .preferredColorScheme(activeTheme.scheme)
        }
        .defaultSize(width: 1060, height: 740)
    }
}

private struct PlatformWorkspace: View {
    @ObservedObject var library: PlatformLibrary
    @Binding var language: String
    @EnvironmentObject private var releaseHistory: AppReleaseHistory
    @EnvironmentObject private var appLock: AppLock
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(ReleaseHistoryDefaults.autoCheckUpdatesKey) private var autoCheckUpdates = true
    @AppStorage("preferences.dismissedRelease") private var dismissedRelease = ""
    private struct RemovalRequest: Equatable {
        let expectedID: UUID?
        let removingCorruptedBackup: Bool
    }

    @State private var selection: String? = ""
    @State private var isImporting = false
    @State private var removalRequest: RemovalRequest?
    @State private var checkingUpdate = false
    @State private var updateOutcome: UpdateCheckOutcome?
    @State private var sheet: WorkspaceSheet?
    private enum WorkspaceSheet: String, Identifiable {
        case directory, output, tools, lock, appearance, displayInsets, language, feedback, changelog, privacy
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

    private var isListeningLocked: Bool {
        appLock.protectsWorkspace && appLock.scope == .listening
    }

    var body: some View {
        let models = overrides
        NavigationSplitView {
            List(selection: $selection) {
                NavigationLink(value: "") {
                    Label(L10n.text("全部耳机"), systemImage: "chart.bar.xaxis")
                }
                if !isListeningLocked, let devices = library.data?.stats.devices, !devices.isEmpty {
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
                if isListeningLocked {
                    // 仅锁定聆听工作台：保留设备目录、耳机工具、音频输出与常规设置可用，敏感报告与数据操作需先解锁。
                    AppUnlockView(customHeading: L10n.text("解锁聆听工作台"))
                } else if let data = library.data {
                    let device = data.stats.devices.first { $0.id == selection } ?? data.stats.combined
                    PlatformReportView(device: device, anchor: data.anchor, coverageStart: data.coverageStart,
                                       modelOverride: models[device.id],
                                       product: product(for: device, override: models[device.id]),
                                       allDevices: data.stats.devices)
                        .id(data.id)
                } else if library.busy {
                    ProgressView(L10n.text("正在读取健康数据…"))
                } else {
                    ContentUnavailableView {
                        Label(L10n.text("暂无耳机聆听记录"), systemImage: "headphones")
                    } description: {
                        if library.hasCorruptedBackup {
                            Text(L10n.text("检测到已损坏的本地导入备份，可先清除后再重新导入。"))
                        }
                    } actions: {
                        Button(L10n.text("导入健康 ZIP 或 XML")) { isImporting = true }
                            .buttonStyle(.borderedProminent)
                        if library.hasCorruptedBackup {
                            Button(L10n.text("清除损坏备份"), role: .destructive) {
                                removalRequest = RemovalRequest(expectedID: nil, removingCorruptedBackup: true)
                            }
                            .buttonStyle(.bordered)
                        }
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
                        if !isListeningLocked, let device = library.data?.stats.devices.first(where: { $0.id == selection }) {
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
                        Button { sheet = .displayInsets } label: {
                            Label(L10n.text("异形屏与边距"), systemImage: "rectangle.dashed")
                        }
                        Button { sheet = .language } label: {
                            Label("\(L10n.text("语言")) · \(L10n.displayName(for: language))", systemImage: "globe")
                        }
                        Button { sheet = .lock } label: {
                            Label(L10n.text("应用锁"), systemImage: "lock.shield")
                        }
                        Divider()
                        Button {
                            guard !checkingUpdate else { return }
                            checkingUpdate = true
                            Task {
                                let outcome = await releaseHistory.checkForUpdatesManually(language: L10n.resolvedLanguage(language))
                                checkingUpdate = false
                                updateOutcome = outcome
                            }
                        } label: {
                            Label(L10n.text(checkingUpdate ? "正在检查更新…" : "检查更新"), systemImage: "arrow.down.circle")
                        }
                        .disabled(checkingUpdate)
                        Toggle(isOn: $autoCheckUpdates) {
                            Label(L10n.text("进入 App 自动检查更新"), systemImage: "arrow.triangle.2.circlepath")
                        }
                        Button { sheet = .changelog } label: {
                            Label(L10n.text("更新日志"), systemImage: "clock.arrow.circlepath")
                        }
                        Button { sheet = .privacy } label: {
                            Label(L10n.text("隐私声明"), systemImage: "hand.raised.square")
                        }
                        Button { sheet = .feedback } label: {
                            Label(L10n.text("意见反馈"), systemImage: "bubble.left")
                        }
                    } label: {
                        Label(L10n.text("设置"), systemImage: "gearshape")
                    }
                    .help(L10n.text("设置"))
                    if !isListeningLocked {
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

                        if library.hasRemovableImport {
                            Button(role: .destructive) {
                                removalRequest = RemovalRequest(
                                    expectedID: library.importedID,
                                    removingCorruptedBackup: library.importedID == nil && library.hasCorruptedBackup
                                )
                            } label: {
                                Label(L10n.text(library.hasImport ? "移除导入记录" : "清除损坏备份"), systemImage: "trash")
                            }
                            .disabled(library.busy)
                        }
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
            case .lock, .tools, .appearance, .displayInsets, .feedback, .changelog, .privacy:
                NavigationStack {
                    Group {
                        switch destination {
                        case .tools: HeadphoneChecksView()
                        case .appearance: PlatformAppearanceControl().navigationTitle(L10n.text("主题"))
                        case .displayInsets: DisplayInsetsSettingsView()
                        case .feedback: PlatformFeedbackView().navigationTitle(L10n.text("意见反馈"))
                        case .changelog: PlatformReleaseHistoryView(language: L10n.resolvedLanguage(language)).navigationTitle(L10n.text("更新日志"))
                        case .privacy: PrivacyPolicyView()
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
                    minWidth: destination == .changelog || destination == .displayInsets || destination == .privacy ? 500 : 420,
                    minHeight: destination == .changelog || destination == .displayInsets || destination == .privacy ? 560 : (destination == .feedback ? 460 : 380)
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
            // 若另一窗口已导入新数据，自动撤销本窗口尚未确认的旧删除对话框。
            if let pending = removalRequest, pending.expectedID != library.importedID {
                removalRequest = nil
            }
        }
        .onChange(of: appLock.protectsWorkspace) { _, locked in
            if locked {
                isImporting = false
                removalRequest = nil
                editingDevice = nil
                #if os(visionOS)
                library.cancelHealthRead()
                #endif
            } else if scenePhase == .active {
                #if os(visionOS)
                Task { await library.refreshHealthIfStale() }
                #endif
            }
        }
        #if os(visionOS)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                if !appLock.protectsWorkspace {
                    Task { await library.refreshHealthIfStale() }
                }
            } else {
                library.cancelHealthRead()
            }
        }
        .onDisappear { library.cancelHealthRead() }
        #endif
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.zip, .xml], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                Task { await library.importFile(url) }
            case .failure(let error):
                library.error = error.localizedDescription
            }
        }
        .confirmationDialog(
            L10n.text(removalRequest?.removingCorruptedBackup == true ? "清除损坏备份" : "移除导入记录"),
            isPresented: Binding(
                get: { removalRequest != nil },
                set: { if !$0 { removalRequest = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let pending = removalRequest {
                Button(L10n.text(pending.removingCorruptedBackup ? "清除损坏备份" : "移除导入记录"), role: .destructive) {
                    removalRequest = nil
                    Task {
                        await library.clearImport(
                            expectedID: pending.expectedID,
                            removingCorruptedBackup: pending.removingCorruptedBackup
                        )
                    }
                }
            }
            Button(L10n.text("取消"), role: .cancel) { removalRequest = nil }
        }
        .alert(L10n.text("健康数据读取失败"), isPresented: Binding(
            get: { library.error != nil },
            set: { if !$0 { library.error = nil } }
        )) {
            if library.hasCorruptedBackup {
                Button(L10n.text("清除损坏备份"), role: .destructive) {
                    library.error = nil
                    Task { await library.clearImport(expectedID: nil, removingCorruptedBackup: true) }
                }
            }
            Button(L10n.text("关闭")) { library.error = nil }
        } message: {
            Text(library.error ?? "")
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
            Button(L10n.text("关闭"), role: .cancel) { updateOutcome = nil }
        } message: {
            Text(updateAlertMessage)
        }
    }

    private var updateAlertTitle: String {
        switch updateOutcome {
        case .updateAvailable(let version, _, _, _, _): return L10n.format("发现新版本 v%@", version)
        case .upToDate: return L10n.text("已是最新版本")
        case .failed, .none: return L10n.text("检查更新失败")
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
}

private struct PlatformAppearanceControl: View {
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35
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

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.text("液态玻璃通透度")).font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(Int((cardTransparency * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $cardTransparency, in: 0...1, step: 0.05)
                HStack(spacing: 6) {
                    ForEach([("凝实", 0.15), ("均衡", 0.35), ("通透", 0.85)], id: \.0) { label, value in
                        Button(L10n.text(label)) {
                            cardTransparency = value
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(abs(cardTransparency - value) < 0.03 ? Color.accentColor : nil)
                    }
                }
            }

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
