import SwiftUI
import WidgetKit

/// Shared formatting helpers, PodsStats style ("4298 h 31 min").
enum Fmt {
    static func hm(_ s: Double) -> String {
        durationParts(s).map { "\($0.value) \($0.unit)" }.joined(separator: " ")
    }

    static func durationParts(_ seconds: Double) -> [(value: Int, unit: String)] {
        let minutes = Int((seconds / 60).rounded())
        if minutes >= 60 { return [(minutes / 60, "h"), (minutes % 60, "min")] }
        if minutes > 0 { return [(minutes, "min")] }
        return [(Int(seconds.rounded()), "s")]
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.year().month(.abbreviated).day().locale(L10n.locale))
    }

    static func time(_ d: Date) -> String { timeFmt.string(from: d) }

    static func dayKey(_ d: Date) -> String { keyFmt.string(from: d) }

    static func prettyDay(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let y = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m, day: d)) else { return key }
        return self.date(date)
    }

    static func prettyMonth(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 2, let y = Int(p[0]), let m = Int(p[1]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m)) else { return key }
        return date.formatted(.dateTime.year().month(.abbreviated).locale(L10n.locale))
    }

    static func symbol(for deviceName: String) -> String {
        HeadphoneCatalog.product(for: deviceName)?.symbol ?? "headphones"
    }

    static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()

    static let keyFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func updated(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(L10n.locale))
    }
}

private enum ListeningTab: Int, CaseIterable, Identifiable {
    case today = 1, reports, devices, profile

    var id: Self { self }

    var title: String {
        switch self {
        case .today: return L10n.text("今天")
        case .reports: return L10n.text("统计")
        case .devices: return L10n.text("设备")
        case .profile: return L10n.text("个人")
        }
    }

    var symbol: String {
        switch self {
        case .today: return "calendar"
        case .reports: return "chart.bar.fill"
        case .devices: return "headphones"
        case .profile: return "person.crop.circle"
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
    @State private var health: (stats: StatsEngine.Computed, coverageStart: Date?)?
    @State private var healthIncludesWeek = false
    @State private var imported: StatsEngine.Computed?
    @State private var backup: HealthExport?
    @State private var importing = false
    @State private var importError: String?
    @AppStorage("preferences.source") private var source = ReportSource.health
    @AppStorage("preferences.countedGap") private var countedGap = 60
    @AppStorage("preferences.healthHistoryDays") private var healthHistoryDays = 0
    @State private var selectedDevice = ""
    @State private var tab: ListeningTab = .today
    @State private var overviewDay: Date?
    @State private var loading = false
    @State private var hasLoaded = false
    @State private var requestingPermissions = false
    @State private var showReadRecovery = false
    @State private var errorText: String? = nil
    @State private var lastUpdated: Date? = nil
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var preferences: Preferences

    private let reader = HealthKitReader()

    private var data: StatsEngine.Computed? { source == .imported ? imported : health?.stats }

    var body: some View {
        let combined = data.flatMap { $0.combined.totalSeconds > 0 ? $0.combined : nil }
        let rawDevices = data?.devices ?? []
        let devices = organizedDevices(rawDevices)
        let anchor = source == .imported ? (backup?.date ?? Date()) : Date()
        listeningTabs(combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor)
            .id("\(preferences.theme.rawValue)|\(preferences.language)")
            .focusedSceneValue(\.listeningTab, $tab)
            .tint(ListeningTheme.accent)
            .background { ListeningTheme.background.ignoresSafeArea() }
            .task(id: preferences.language) { await ListeningReminder.shared.refresh() }
            .onReceive(ListeningReminder.shared.$summaryRequested) { requested in
                guard requested else { return }
                Task {
                    if ListeningReminder.shared.takeSummaryRequest() { await openDailySummary() }
                }
            }
            .onOpenURL { url in
                if #available(iOS 16.2, *), url == ListeningActivityAttributes.summaryURL {
                    Task { await openDailySummary() }
                }
            }
            .task {
                await restoreImport()
                if source == .health {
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
                refreshSnapshot()
                if value == .health { Task { await load() } }
            }
            .onChange(of: preferences.language) { _ in refreshSnapshot() }
            .onChange(of: preferences.dailyLimit) { _ in refreshSnapshot() }
            .onChange(of: countedGap) { _ in
                Task {
                    await restoreImport()
                    if source == .health { await load() }
                }
            }
            .onChange(of: healthHistoryDays) { _ in
                if source == .health { Task { await load() } }
            }
            .onChange(of: scenePhase) { phase in
                // 连续授权弹窗会反复激活场景，避免每次关闭弹窗都读取整段健康记录。
                if phase == .active && !requestingPermissions {
                    Task { await ListeningReminder.shared.refresh() }
                    if source == .health && hasLoaded { Task { await load() } }
                }
            }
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
        switch destination {
        case .today:
            TodayView(combined: combined, devices: devices,
                      hasLoaded: source == .imported || hasLoaded || errorText != nil,
                      errorText: source == .health ? errorText : nil,
                      lastUpdated: source == .health ? lastUpdated : nil,
                      anchor: anchor, source: source,
                      coverageStart: source == .health ? health?.coverageStart : nil,
                      selectedDay: $overviewDay, onRefresh: refresh)
                .listeningBarBackground(for: .tabBar)
        case .reports:
            StatsTabView(combined: combined, devices: devices, anchor: anchor,
                         revision: source == .health ? lastUpdated : backup?.date,
                         coverageStart: source == .health ? health?.coverageStart : nil,
                         selectedID: $selectedDevice, onRefresh: refresh)
        case .devices:
            DevicesView(combined: combined, devices: devices, rawDevices: rawDevices, anchor: anchor,
                        revision: source == .health ? lastUpdated : backup?.date, onRefresh: refresh) { device in
                selectedDevice = device.id
                tab = .reports
            }
        case .profile:
            NavigationStack {
                SettingsView(source: $source, requestingPermissions: $requestingPermissions,
                             combined: combined, devices: devices, backup: backup, importing: importing,
                             importFile: startImport, removeImport: removeImport, importError: importError)
                    .toolbar(.hidden, for: .navigationBar)
                    .listeningBarBackground(for: .tabBar)
            }
        }
    }

    private func restartRead(days: Int) {
        if healthHistoryDays == days { Task { await load() } } else { healthHistoryDays = days }
    }

    private func refreshSnapshot() {
        refreshLiveActivity()
        let engine = StatsEngine()
        let observedAt = source == .health ? lastUpdated : backup?.date
        let day = engine.calendar.startOfDay(for: observedAt ?? Date())
        do {
            if let device = data?.combined, device.totalSeconds > 0,
               let end = engine.calendar.date(byAdding: .day, value: 1, to: day) {
                let stats = engine.report(for: device, in: day..<end)
                let dayKeys = (-6...0).map { offset in
                    engine.calendar.date(byAdding: .day, value: offset, to: day).map(engine.dayKey)
                }
                func recentTotals(for library: LibraryStats) -> [Double] {
                    dayKeys.map { key in key.flatMap { library.dailyTotals[$0] } ?? 0 }
                }
                let includesWeek = source == .imported || healthIncludesWeek
                var snapshot = ListeningSnapshot(day: day, todaySeconds: stats.totalSeconds,
                                                 dailySeconds: includesWeek ? recentTotals(for: device.library) : [],
                                                 hourlySeconds: (0..<24).map { stats.library.hourlyTotals[$0] ?? 0 },
                                                 totalSeconds: device.totalSeconds, sessions: stats.sessionCount,
                                                 language: preferences.language)
                snapshot.updatedAt = observedAt
                snapshot.dailyGoalMinutes = source == .health && preferences.dailyLimit > 0 ? preferences.dailyLimit : nil
                snapshot.headphones = organizedDevices(data?.devices ?? []).prefix(ListeningSnapshot.watchHeadphoneLimit).map {
                    ListeningSnapshot.Headphone(id: $0.id, name: preferences.name(for: $0),
                                                todaySeconds: $0.library.dailyTotals[engine.dayKey(day), default: 0],
                                                totalSeconds: $0.totalSeconds,
                                                dailySeconds: includesWeek ? recentTotals(for: $0.library) : nil,
                                                iconName: preferences.model(for: $0).map(Fmt.symbol))
                }
                try snapshot.save()
                WatchSummarySync.shared.publish(snapshot)
            } else {
                try ListeningSnapshot.clear()
                WatchSummarySync.shared.publish(nil)
            }
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            // 小组件缓存写入失败时保留上一份可用快照。
            print("Listening widget snapshot: \(error.localizedDescription)")
        }
    }

    private func refreshLiveActivity() {
        guard #available(iOS 16.2, *) else { return }
        let activity = ListeningLiveActivity.shared
        let engine = StatsEngine()
        let now = Date()
        guard source == .health else {
            activity.clear()
            return
        }
        // 冷启动等待 HealthKit 读取时，系统仍可显示未过期的上一份快照。
        guard let lastUpdated else { return }
        guard engine.calendar.isDate(lastUpdated, inSameDayAs: now),
              let day = engine.calendar.dateInterval(of: .day, for: now),
              let device = health?.stats.combined, device.totalSeconds > 0 else {
            activity.clear()
            return
        }
        let seconds = device.library.dailyTotals[engine.dayKey(now), default: 0]
        activity.publish(day: day.start, endOfDay: day.end, seconds: seconds, goalMinutes: preferences.dailyLimit,
                         updatedAt: lastUpdated, language: preferences.language)
    }

    private func organizedDevices(_ devices: [DeviceStats]) -> [DeviceStats] {
        let available = Set(devices.map(\.id))
        let groups = Dictionary(grouping: devices) { device -> String in
            if let parent = preferences.groups[device.id], available.contains(parent) { return parent }
            return device.id
        }
        return devices.compactMap { device in
            guard !preferences.hidden.contains(device.id), let members = groups[device.id] else { return nil }
            let others = members.filter { $0.id != device.id && !preferences.hidden.contains($0.id) }
            return others.isEmpty ? device : StatsEngine().merged(device, with: others)
        }
    }

    private func load() async {
        if loading { return }
        loading = true
        if !hasLoaded { errorText = nil }
        UserDefaults.standard.set(true, forKey: "health.readInProgress")
        defer {
            UserDefaults.standard.removeObject(forKey: "health.readInProgress")
            loading = false
        }
        let gap = countedGap
        let days = healthHistoryDays
        do {
            let (rows, coverageStart) = try await reader.fetchWithCoverage(days: days)
            let result = await Task.detached(priority: .userInitiated) {
                StatsEngine().compute(samples: rows, countedGap: gap)
            }.value
            health = (result, coverageStart)
            healthIncludesWeek = days == 0 || days >= 7
            if days == 0 && source == .health { LeaderboardSync.publish(result.combined) }
            let readAt = Date()
            lastUpdated = readAt
            refreshSnapshot()
            errorText = nil
            if source == .health {
                await updateReminderSummary(result.combined, readAt: readAt)
            }
        } catch {
            errorText = error.localizedDescription
        }
        hasLoaded = true
        if gap != countedGap || days != healthHistoryDays {
            Task { await load() }
        }
    }

    private func refresh() async {
        if source == .health { await load() }
    }

    private func updateReminderSummary(_ device: DeviceStats, readAt: Date) async {
        let engine = StatsEngine()
        guard let day = device.library.dailyTotals.keys.max(), let date = engine.dayDate(day),
              let interval = engine.calendar.dateInterval(of: .day, for: date) else {
            await ListeningReminder.shared.updateSummary(nil)
            return
        }
        let stats = engine.report(for: device, in: interval.start..<interval.end)
        await ListeningReminder.shared.updateSummary(.init(
            day: day, seconds: stats.totalSeconds, sessions: stats.sessionCount,
            averageDecibels: stats.measuredSeconds > 0 ? stats.avgDb : nil, readAt: readAt))
    }

    private func openDailySummary() async {
        overviewDay = nil
        tab = .today
        if hasLoaded { await refresh() }
    }

    private func restoreImport() async {
        do {
            let gap = countedGap
            let result = try await Task.detached {
                try HealthExport.restore().map { ($0, StatsEngine().compute(samples: $0.samples, countedGap: gap)) }
            }.value
            guard gap == countedGap else { return }
            if let (export, data) = result {
                backup = export
                imported = data
                if source == .imported { refreshSnapshot() }
            } else if source == .imported {
                source = .health
            }
        } catch {
            importError = error.localizedDescription
            if source == .imported { source = .health }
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
                let (export, data) = try await Task.detached(priority: .userInitiated) {
                    let export = try HealthExport.read(url)
                    let data = StatsEngine().compute(samples: export.samples, countedGap: gap)
                    try export.save()
                    return (export, data)
                }.value
                backup = export
                imported = data
                selectedDevice = ""
                overviewDay = nil
                source = .imported
                refreshSnapshot()
                tab = .reports
            } catch {
                importError = error.localizedDescription
            }
        }
    }

    private func removeImport() {
        do {
            try HealthExport.remove()
            source = .health
            backup = nil
            imported = nil
            refreshSnapshot()
            importError = nil
        } catch {
            importError = error.localizedDescription
        }
    }
}

struct VolumeBadge: View {
    let avgDb: Double
    var body: some View {
        Label(L10n.format("平均音量 %@ dB", String(format: "%.1f", avgDb)),
              systemImage: avgDb < 80 ? "speaker.wave.2" : "exclamationmark.triangle")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(avgDb < 80 ? ListeningTheme.text : ListeningTheme.warning)
    }
}

struct HourlyBars: View {
    let hourly: [Int: Double]
    var height: CGFloat = 64
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            let data = (0..<24).map { (label: String(format: "%02d:00", $0), seconds: hourly[$0] ?? 0) }
            ListeningBars(data: data, height: height, showsLabels: false)
            HStack {
                Text("00:00")
                Spacer()
                Text("06:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("18:00")
                Spacer()
                Text("24:00")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(ListeningTheme.secondary)
            .accessibilityHidden(true)
        }
    }
}

/// 24-hour ring: one arc segment per hour, opacity by listening share, supports tap selection.
struct HourlyRing: View {
    let hourly: [Int: Double]
    @State private var selectedHour: Int?
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let maxSec = max(hourly.values.max() ?? 1, 1)
        let peak = hourly.max(by: { $0.value < $1.value })
        let activeHour = selectedHour ?? peak?.key
        let activeValue = activeHour.map { hourly[$0] ?? 0 } ?? 0

        ZStack {
            ForEach(0..<24, id: \.self) { h in
                let frac = (hourly[h] ?? 0) / maxSec
                let isSelected = activeHour == h && activeValue > 0
                Circle()
                    .trim(from: CGFloat(h) / 24 + 0.003, to: CGFloat(h + 1) / 24 - 0.003)
                    .stroke(
                        ListeningTheme.accent.opacity(appeared || reduceMotion ? (0.14 + 0.86 * frac) : 0.08),
                        style: StrokeStyle(lineWidth: isSelected ? 19 : 15, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.78).delay(Double(h) * 0.012),
                               value: appeared)
                    .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.76), value: isSelected)
            }
            VStack(spacing: 3) {
                if let hour = activeHour, activeValue > 0 || selectedHour != nil {
                    Text(String(format: "%02d:00", hour))
                        .font(.headline.monospacedDigit())
                        .contentTransition(reduceMotion ? .identity : .numericText())
                    if selectedHour != nil {
                        Text(Fmt.hm(activeValue))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.accent)
                            .contentTransition(reduceMotion ? .identity : .numericText())
                    } else {
                        Text(L10n.text("最常听的时段"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                } else {
                    Text(L10n.text("暂无"))
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
        }
        .frame(width: 174, height: 174)
        .contentShape(Circle())
        .gesture(
            SpatialTapGesture().onEnded { value in
                let center = CGPoint(x: 87, y: 87)
                let dx = value.location.x - center.x
                let dy = value.location.y - center.y
                let dist = hypot(dx, dy)
                guard dist >= 32 else {
                    selectedHour = nil
                    return
                }
                var angle = atan2(dy, dx) + .pi / 2
                if angle < 0 { angle += 2 * .pi }
                let hour = min(23, max(0, Int((angle / (2 * .pi)) * 24)))
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.76)) {
                    selectedHour = selectedHour == hour ? nil : hour
                }
            }
        )
        .onAppear { appeared = true }
    }
}
