// iOS/iPadOS 主根视图：四标签页（概览/统计/设备/个人）导航与应用锁集成。

import SwiftUI

private enum ListeningTab: Int, CaseIterable, Identifiable {
    case today = 1, reports, devices, profile

    var id: Self { self }

    var title: String {
        switch self {
        case .today: return L10n.text("概览")
        case .reports: return L10n.text("统计")
        case .devices: return L10n.text("设备")
        case .profile: return L10n.text("个人")
        }
    }

    var symbol: String {
        switch self {
        case .today: return "square.grid.2x2"
        case .reports: return "chart.bar.fill"
        case .devices: return "headphones"
        case .profile: return "person.crop.circle"
        }
    }

    var protectedTab: AppLock.ProtectedTab {
        switch self {
        case .today: return .today
        case .reports: return .reports
        case .devices: return .devices
        case .profile: return .profile
        }
    }
}

private struct ListeningTabKey: FocusedValueKey {
    typealias Value = Binding<ListeningTab>
}

private extension FocusedValues {
    var listeningTab: Binding<ListeningTab>? {
        get { self[ListeningTabKey.self] }
        set { self[ListeningTabKey.self] = newValue }
    }
}

struct ListeningNavigationCommands: Commands {
    @FocusedBinding(\.listeningTab) private var selectedTab

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            ForEach(ListeningTab.allCases) { destination in
                Button(destination.title) { selectedTab = destination }
                    .keyboardShortcut(KeyEquivalent(Character(String(destination.rawValue))), modifiers: .command)
                    .disabled(selectedTab == nil)
            }
        }
    }
}

struct ContentView: View {
    @State private var library: ListeningLibrary?
    @State private var hasBackup = false
    @State private var didStart = false
    @State private var importing = false
    @State private var importError: String?
    @AppStorage("preferences.source") private var source = ReportSource.health
    @AppStorage("preferences.countedGap") private var countedGap = 60
    @AppStorage("preferences.healthHistoryDays") private var healthHistoryDays = 0
    @State private var selectedDevice = ""
    @State private var tab: ListeningTab = .today
    @State private var overviewDay: Date?
    @State private var showDataSource = false
    @State private var loading = false
    @State private var hasLoaded = false
    @State private var requestingPermissions = false
    @State private var showReadRecovery = false
    @State private var errorText: String? = nil
    @State private var lastLoadedAt: Date? = nil
    @State private var currentDay = Calendar.current.startOfDay(for: Date())
    @State private var manualRevision = 0
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var preferences: Preferences
    @EnvironmentObject private var appLock: AppLock

    private var currentWallpaperPage: WallpaperPage {
        switch tab {
        case .today: return .today
        case .reports: return .report
        case .devices: return .devices
        case .profile: return .profile
        }
    }

    private let reader = HealthKitReader()

    private var data: ListeningLibrary? { library?.source == source ? library : nil }
    private var organization: DeviceOrganization {
        DeviceOrganization(groups: preferences.groups, hidden: preferences.hidden)
    }

    private var pendingImportGap: Int? {
        guard source == .imported, !importing, data?.gap != countedGap else { return nil }
        return countedGap
    }

    var body: some View {
        let combined = data?.combined
        let rawDevices = data?.stats.devices ?? []
        let devices = data?.devices ?? []
        // 使用稳定的自然日锚点，避免 ContentView 重绘时因毫秒级 Date() 变化触发所有标签页整树重算。
        let anchor = source == .imported ? (data?.observedAt ?? currentDay) : currentDay
        listeningTabs(combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor)
            .id("\(preferences.theme.rawValue)|\(preferences.autoHolidayTheme)|\(preferences.theme.resolvedEffective.rawValue)|\(preferences.language)|\(preferences.resolvedLanguage)|\(preferences.uiStyle.rawValue)")
            .focusedSceneValue(\.listeningTab, $tab)
            .environment(\.allowsManualSession, source == .health)
            .tint(ListeningTheme.accent)
            .background { ListeningBackdrop(page: currentWallpaperPage).ignoresSafeArea() }
            .task(id: preferences.resolvedLanguage) {
                if source == .imported { await ListeningReminder.shared.updateSummary(nil) }
                else { await ListeningReminder.shared.refresh() }
            }
            .onReceive(ListeningReminder.shared.$summaryRequested) { requested in
                guard requested else { return }
                Task {
                    if ListeningReminder.shared.takeSummaryRequest() { await openDailySummary() }
                }
            }
            .onOpenURL { url in
                if url == ListeningLink.today {
                    Task { await openDailySummary() }
                }
            }
            .task {
                guard !didStart else { return }
                didStart = true
                if source == .health {
                    do { hasBackup = try HealthExport.hasBackup() }
                    catch { importError = error.localizedDescription }
                    if UserDefaults.standard.bool(forKey: "health.readInProgress") {
                        errorText = L10n.text("上一次读取中断。可先读取较短的历史，再到个人页扩大范围。")
                        showReadRecovery = true
                    } else {
                        await load()
                    }
                }
            }
            .confirmationDialog(L10n.text("恢复健康记录读取"), isPresented: $showReadRecovery, titleVisibility: .visible) {
                Button(L10n.text("今天")) { restartRead(days: 1) }
                Button(L10n.text("近 7 天")) { restartRead(days: 7) }
                Button(L10n.text("近 30 天")) { restartRead(days: 30) }
                Button(L10n.text("全部")) { restartRead(days: 0) }
            } message: {
                Text(L10n.text("上一次读取中断。可先读取较短的历史，再到个人页扩大范围。"))
            }
            .onChange(of: source) { value in
                selectedDevice = ""
                overviewDay = nil
                if library?.source != value { library = nil }
                if value == .health {
                    hasLoaded = false
                    Task { await load() }
                } else {
                    Task { await ListeningReminder.shared.updateSummary(nil) }
                }
            }
            .task(id: pendingImportGap) {
                if let gap = pendingImportGap { await restoreImport(gap: gap) }
            }
            .task(id: DeviceOrganization.Request(revision: data?.revision, layout: organization)) {
                await reorganizeDevices()
            }
            .onChange(of: data?.revision) { _ in
                if !devices.contains(where: { $0.id == selectedDevice }) { selectedDevice = "" }
                refreshSnapshot()
            }
            .onChange(of: preferences.language) { _ in refreshSnapshot() }
            .onChange(of: preferences.dailyLimit) { _ in refreshSnapshot() }
            .onChange(of: preferences.names) { _ in refreshSnapshot() }
            .onChange(of: preferences.models) { _ in refreshSnapshot() }
            .onChange(of: countedGap) { _ in
                if source == .health { Task { await load() } }
            }
            .onChange(of: healthHistoryDays) { _ in
                if source == .health { Task { await load() } }
            }
            .onChange(of: scenePhase) { phase in
                // 连续授权弹窗或切回前台时加入 180 秒冷却防抖；若跨过午夜自然日则立即刷新数据避免页面仍停在昨天。
                if phase == .active && !requestingPermissions {
                    let crossedDay = handleDayBoundaryIfNeeded()
                    Task { await ListeningReminder.shared.refresh() }
                    if source == .health && hasLoaded && !crossedDay {
                        let elapsed = lastLoadedAt.map { Date().timeIntervalSince($0) } ?? .infinity
                        if elapsed >= 180 {
                            Task { await load() }
                        } else {
                            DiagnosticsLogger.shared.record(.perf, category: "HealthKit", "切回前台跳过全量重扫（距上次读取 \(Int(elapsed))s）")
                        }
                    }
                } else if phase == .background {
                    ListeningReminder.shared.pauseAnalysis()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                if scenePhase == .active { _ = handleDayBoundaryIfNeeded() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                if scenePhase == .active { _ = handleDayBoundaryIfNeeded() }
            }
            .onReceive(NotificationCenter.default.publisher(for: ManualSessionStore.didChangeNotification)) { _ in
                manualRevision &+= 1
                if source == .health { Task { await load() } }
            }
    }

    @discardableResult
    private func handleDayBoundaryIfNeeded() -> Bool {
        let now = Date()
        let today = Calendar.current.startOfDay(for: now)
        let loadedPreviousDay = lastLoadedAt.map { !Calendar.current.isDate($0, inSameDayAs: now) } ?? false
        guard today != currentDay || loadedPreviousDay else { return false }

        let previousDay = currentDay
        currentDay = today
        if overviewDay == previousDay {
            overviewDay = nil
        }
        DiagnosticsLogger.shared.record(.info, category: "Clock", "检测到自然日切换，自动刷新今日聆听数据")
        Task {
            await ListeningReminder.shared.refresh()
            if source == .health && !requestingPermissions {
                await load()
            }
        }
        return true
    }

    @ViewBuilder
    private func listeningTabs(combined: DeviceStats?, devices: [DeviceStats],
                               rawDevices: [DeviceStats], anchor: Date) -> some View {
        if #available(iOS 18, *) {
            TabView(selection: $tab) {
                ForEach(ListeningTab.allCases) { destination in
                    Tab(value: destination) {
                        tabPage(destination, combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor)
                    } label: {
                        Label(destination.title, systemImage: destination.symbol)
                    }
                }
            }
            .tabViewStyle(.sidebarAdaptable)
        } else {
            TabView(selection: $tab) {
                ForEach(ListeningTab.allCases) { destination in
                    tabPage(destination, combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor)
                        .tabItem { Label(destination.title, systemImage: destination.symbol) }
                        .tag(destination)
                }
            }
        }
    }

    @ViewBuilder
    private func tabPage(_ destination: ListeningTab, combined: DeviceStats?, devices: [DeviceStats],
                         rawDevices: [DeviceStats], anchor: Date) -> some View {
        if appLock.isTabLocked(destination.protectedTab) {
            AppUnlockView(protectedTab: destination.protectedTab)
                .listeningBarBackground(for: .tabBar)
        } else {
            unlockedTabPage(destination, combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor)
        }
    }

    @ViewBuilder
    private func unlockedTabPage(_ destination: ListeningTab, combined: DeviceStats?, devices: [DeviceStats],
                                 rawDevices: [DeviceStats], anchor: Date) -> some View {
        switch destination {
        case .today:
            TodayView(library: data,
                      hasLoaded: source == .imported ? data != nil : hasLoaded || errorText != nil,
                      errorText: source == .health ? errorText : nil,
                      anchor: anchor, source: source,
                      selectedDay: $overviewDay, onRefresh: refresh, openDataSource: openDataSource)
                .listeningBarBackground(for: .tabBar)
        case .reports:
            StatsTabView(combined: combined, leaderboardCombined: data?.leaderboardCombined,
                         devices: devices, anchor: anchor,
                         revision: data?.revision,
                         coverageStart: data?.coverageStart,
                         selectedID: $selectedDevice, onRefresh: refresh, openDataSource: openDataSource)
        case .devices:
            DevicesView(combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor,
                        revision: data?.revision, onRefresh: refresh) { device in
                selectedDevice = device.id
                tab = .reports
            }
        case .profile:
            NavigationStack {
                SettingsView(requestingPermissions: $requestingPermissions, showDataSource: $showDataSource,
                             source: source, importError: importError)
                    .toolbar(.hidden, for: .navigationBar)
                    .listeningBarBackground(for: .tabBar)
                    .navigationDestination(isPresented: $showDataSource) {
                        DataSourceSettings(source: $source, hasBackup: hasBackup,
                                           exportDate: source == .imported ? data?.observedAt : nil,
                                           importing: importing, importFile: startImport,
                                           removeImport: removeImport, importError: importError)
                    }
            }
        }
    }

    private func openDataSource() {
        tab = .profile
        showDataSource = true
    }

    private func restartRead(days: Int) {
        if healthHistoryDays == days { Task { await load() } } else { healthHistoryDays = days }
    }

    private func refreshSnapshot() {
        ListeningSnapshotPublisher(library: data, source: source, preferences: preferences).publish()
    }

    private func reorganizeDevices() async {
        let layout = organization
        guard let current = data, current.organization != layout else { return }
        let result = await Task.detached(priority: .userInitiated) {
            current.reorganized(using: layout)
        }.value
        guard !Task.isCancelled, data?.revision == current.revision, organization == layout else { return }
        library = result
    }

    private func load() async {
        guard source == .health, !loading else { return }
        loading = true
        if !hasLoaded { errorText = nil }
        UserDefaults.standard.set(true, forKey: "health.readInProgress")
        defer {
            UserDefaults.standard.removeObject(forKey: "health.readInProgress")
            loading = false
        }
        // 授权、读取期间切换范围或新增/删除手动补记时，只提交最新状态下的结果。
        while source == .health && !Task.isCancelled {
            let gap = countedGap
            let days = healthHistoryDays
            let manualVer = manualRevision
            do {
                let readStart = ContinuousClock.now
                let (healthRows, coverageStart) = try await reader.fetchWithCoverage(days: days)
                let readAt = Date()
                let manualRows = ManualSessionStore.snapshotSamples(since: coverageStart, upTo: readAt)
                let rows = manualRows.isEmpty ? healthRows : (healthRows + manualRows)
                let readMs = Int(readStart.duration(to: .now).components.seconds * 1000)
                    + Int(readStart.duration(to: .now).components.attoseconds / 1_000_000_000_000_000)
                guard source == .health, !Task.isCancelled else { return }
                if gap != countedGap || days != healthHistoryDays || manualVer != manualRevision { continue }
                let layout = organization
                let computeStart = ContinuousClock.now
                let (result, summary) = await Task.detached(priority: .userInitiated) {
                    let engine = StatsEngine()
                    let stats = engine.compute(samples: rows, countedGap: gap)
                    // 排行榜仅统计 HealthKit 实测记录，避免手动补记影响榜单公平性。
                    let measuredCombined = manualRows.isEmpty
                        ? stats.combined
                        : engine.compute(samples: healthRows, countedGap: gap).combined
                    let result = ListeningLibrary(source: .health, observedAt: readAt, coverageStart: coverageStart,
                                                  includesWeek: days == 0 || days >= 7, gap: gap,
                                                  stats: stats, leaderboardCombined: measuredCombined,
                                                  organization: layout)
                    let summary = ListeningReminder.Summary.latest(in: result, engine: engine)
                    return (result, summary)
                }.value
                let computeMs = Int(computeStart.duration(to: .now).components.seconds * 1000)
                    + Int(computeStart.duration(to: .now).components.attoseconds / 1_000_000_000_000_000)
                guard source == .health, !Task.isCancelled else { return }
                if gap != countedGap || days != healthHistoryDays || manualVer != manualRevision { continue }
                library = result
                lastLoadedAt = Date()
                DiagnosticsLogger.shared.updateHealthMetrics(sampleCount: rows.count, readMs: readMs, computeMs: computeMs)
                if days == 0, let measured = result.leaderboardCombined { LeaderboardSync.publish(measured) }
                errorText = nil
                hasLoaded = true
                await ListeningReminder.shared.updateSummary(summary)
            } catch is CancellationError {
                return
            } catch {
                guard source == .health else { return }
                errorText = error.localizedDescription
                DiagnosticsLogger.shared.record(.error, category: "HealthKit", error.localizedDescription)
                hasLoaded = true
            }
            if gap == countedGap && days == healthHistoryDays && manualVer == manualRevision { return }
        }
    }

    private func refresh() async {
        if source == .health { await load() }
    }

    private func openDailySummary() async {
        overviewDay = nil
        tab = .today
        if hasLoaded { await refresh() }
    }

    private func restoreImport(gap: Int) async {
        let layout = organization
        do {
            let result = try await Task.detached(priority: .userInitiated) {
                try HealthExport.restore().map { ListeningLibrary(export: $0, gap: gap, organization: layout) }
            }.value
            guard !Task.isCancelled, pendingImportGap == gap else { return }
            hasBackup = result != nil
            if let result {
                library = result
                importError = nil
            } else {
                source = .health
            }
        } catch {
            guard !Task.isCancelled, pendingImportGap == gap else { return }
            importError = error.localizedDescription
            source = .health
        }
    }

    private func startImport(_ url: URL) {
        guard !importing else { return }
        importing = true
        importError = nil
        Task {
            defer { importing = false }
            do {
                let gap = countedGap
                let layout = organization
                let result = try await Task.detached(priority: .userInitiated) {
                    let export = try HealthExport.read(url)
                    let result = ListeningLibrary(export: export, gap: gap, organization: layout)
                    try export.save()
                    return result
                }.value
                hasBackup = true
                library = result
                selectedDevice = ""
                overviewDay = nil
                source = .imported
                showDataSource = false
                tab = .reports
            } catch {
                importError = error.localizedDescription
            }
        }
    }

    private func removeImport() {
        do {
            try HealthExport.remove()
            hasBackup = false
            source = .health
            importError = nil
        } catch {
            importError = error.localizedDescription
        }
    }
}
