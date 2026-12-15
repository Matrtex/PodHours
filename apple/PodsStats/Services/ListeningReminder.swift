// 每日聆听总结本地通知调度器。

import SwiftUI
import UIKit
import UserNotifications

@MainActor
final class ListeningReminder: ObservableObject {
    static let shared = ListeningReminder()
    nonisolated static let scheduleID = "podsstats.daily-listening-reminder"
    private static let fallbackDays = 14
    private static var allScheduleIDs: [String] {
        [scheduleID] + (0..<fallbackDays).map { "\(scheduleID).day.\($0)" }
    }

    nonisolated static func isReminderIdentifier(_ id: String) -> Bool {
        id == scheduleID || id.hasPrefix("\(scheduleID).day.")
    }
    private static let enabledKey = "preferences.listeningReminder.enabled"
    private static let timeKey = "preferences.listeningReminder.minuteOfDay"
    private static let includeSummaryKey = "preferences.listeningReminder.includeSummary"
    private static let useAIKey = "preferences.listeningReminder.useAI"
    private static let summaryContentKey = "podsstats.includes-listening-summary"
    private static let summaryCache = URL.cachesDirectory.appendingPathComponent("ListeningReminderSummary.json")

    struct Summary: Codable, Equatable {
        let day: String
        let seconds: Double
        let sessions: Int
        let averageDecibels: Double?
        let readAt: Date

        var isRecent: Bool { (0...86_400).contains(Date().timeIntervalSince(readAt)) }

        static func latest(in library: ListeningLibrary, engine: StatsEngine) -> Summary? {
            guard let device = library.combined, let day = device.library.dailyTotals.keys.max() else { return nil }
            let readAt = library.observedAt
            let stats: DeviceStats
            if day == engine.dayKey(readAt), let current = library.anchorReport {
                stats = current
            } else {
                guard let date = engine.dayDate(day), let interval = engine.calendar.dateInterval(of: .day, for: date) else { return nil }
                stats = engine.report(for: device, in: interval.start..<interval.end)
            }
            return Summary(day: day, seconds: stats.totalSeconds, sessions: stats.sessionCount,
                           averageDecibels: stats.measuredSeconds > 0 ? stats.avgDb : nil, readAt: readAt)
        }
    }

    @Published private(set) var enabled: Bool
    @Published private(set) var minuteOfDay: Int
    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined
    @Published private(set) var busy = false
    @Published private(set) var failed = false
    @Published private(set) var summaryRequested = false
    @Published private(set) var includeSummary: Bool
    @Published private(set) var useAI: Bool
    @Published private(set) var generating = false
    @Published private(set) var insight: String?
    @Published private var latestSummary: Summary?
    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard
    private var insightInput: ListeningReminderInsight?
    private var generation: Task<Void, Never>?
    private var refreshQueued = false

    private init() {
        let defaults = UserDefaults.standard
        let storedMinute = defaults.object(forKey: Self.timeKey) as? Int ?? 20 * 60
        enabled = defaults.bool(forKey: Self.enabledKey)
        minuteOfDay = (0..<1440).contains(storedMinute) ? storedMinute : 20 * 60
        let includeSummary = defaults.bool(forKey: Self.includeSummaryKey)
        self.includeSummary = includeSummary
        useAI = defaults.bool(forKey: Self.useAIKey)
        if enabled, includeSummary, let data = try? Data(contentsOf: Self.summaryCache) {
            latestSummary = try? JSONDecoder().decode(Summary.self, from: data)
        }
    }

    private var canSchedule: Bool {
        authorization == .authorized || authorization == .provisional || authorization == .ephemeral
    }

    func refresh() async {
        guard !busy else {
            refreshQueued = true
            return
        }
        busy = true
        defer { finishScheduling() }

        authorization = await center.notificationSettings().authorizationStatus
        guard enabled, canSchedule else {
            clearInsight()
            if enabled { removeNotifications() }
            return
        }
        if let latestSummary, !latestSummary.isRecent {
            self.latestSummary = nil
            persistSummary()
            removeNotifications()
        }
        let pending = await center.pendingNotificationRequests()
        let requests = makeRequests(minuteOfDay)
        failed = false
        if !matches(pending, requests) {
            do {
                try await schedule(requests)
            } catch {
                failed = true
                // AI 替换失败时保留已排好的统计提醒；撤销摘要授权时必须清掉旧摘要内容。
                let targetIncludesSummary = requests.contains {
                    ($0.content.userInfo[Self.summaryContentKey] as? Bool) == true
                }
                if !targetIncludesSummary {
                    let staleSummaryIDs = pending
                        .filter {
                            Self.isReminderIdentifier($0.identifier)
                                && ($0.content.userInfo[Self.summaryContentKey] as? Bool) == true
                        }
                        .map(\.identifier)
                    if !staleSummaryIDs.isEmpty {
                        center.removePendingNotificationRequests(withIdentifiers: staleSummaryIDs)
                    }
                }
                return
            }
        }
        prepareInsight()
    }

    /// 申请通知权限与创建定时提醒分开，便于在设置中单独授权。
    func requestAuthorizationIfNeeded() async throws {
        authorization = await center.notificationSettings().authorizationStatus
        if authorization == .notDetermined {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
            authorization = await center.notificationSettings().authorizationStatus
        }
    }

    func setEnabled(_ value: Bool, minute: Int) async {
        guard !busy else { return }
        busy = true
        failed = false
        defer { finishScheduling() }
        guard value else {
            removeNotifications()
            clearInsight()
            setEnabled(false)
            persistSummary()
            return
        }

        do {
            try await requestAuthorizationIfNeeded()
            guard canSchedule else { return }
            let requests = makeRequests(minute)
            try await schedule(requests)
            saveMinute(minute)
            setEnabled(true)
            persistSummary()
            if !matches(requests, makeRequests(minute)) { refreshQueued = true }
            prepareInsight()
        } catch {
            failed = true
        }
    }

    func updateTime(_ minute: Int) async {
        guard !busy else { return }
        if enabled {
            await setEnabled(true, minute: minute)
        } else {
            saveMinute(minute)
        }
    }

    func updateSummary(_ summary: Summary?) async {
        guard latestSummary != summary else {
            if summary == nil { await refresh() }
            return
        }
        latestSummary = summary
        guard includeSummary else { return }
        if summary == nil {
            clearInsight()
            removeNotifications()
        }
        persistSummary()
        if enabled { await refresh() }
    }

    func setIncludeSummary(_ value: Bool) async {
        guard includeSummary != value else { return }
        includeSummary = value
        defaults.set(value, forKey: Self.includeSummaryKey)
        persistSummary()
        if !value {
            clearInsight()
            removeNotifications()
        }
        if enabled { await refresh() }
    }

    func setUseAI(_ value: Bool) async {
        guard useAI != value else { return }
        useAI = value
        defaults.set(value, forKey: Self.useAIKey)
        if !value {
            clearInsight()
            removeNotifications()
        }
        if enabled { await refresh() }
    }

    private func removeNotifications() {
        center.removePendingNotificationRequests(withIdentifiers: Self.allScheduleIDs)
        center.removeDeliveredNotifications(withIdentifiers: Self.allScheduleIDs)
    }

    private func schedule(_ targets: [UNNotificationRequest]) async throws {
        let targetIDs = Set(targets.map(\.identifier))
        let obsoleteIDs = Self.allScheduleIDs.filter { !targetIDs.contains($0) }
        if !obsoleteIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: obsoleteIDs)
        }
        for request in targets {
            try await center.add(request)
        }
    }

    private func clearInsight() {
        guard insightInput != nil else { return }
        generation?.cancel()
        generation = nil
        insightInput = nil
        generating = false
        insight = nil
    }

    func pauseAnalysis() {
        if generating { clearInsight() }
    }

    /// 通知先使用本机统计。只有最新任务可以在生成成功后更新同一个系统提醒。
    private func prepareInsight() {
        guard useAI, includeSummary, let latestSummary, latestSummary.isRecent else {
            clearInsight()
            return
        }
        let input = ListeningReminderInsight(summary: latestSummary, locale: L10n.locale)
        if insightInput == input, generating || insight != nil { return }
        clearInsight()
        guard UIApplication.shared.applicationState == .active, !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
        insightInput = input
        generating = true
        generation = Task(priority: .utility) {
            let result = await input.generate()
            guard !Task.isCancelled, insightInput == input else { return }
            generating = false
            generation = nil
            guard let result, input.locale == L10n.locale else { return }
            insight = result
            await refresh()
        }
    }

    private func persistSummary() {
        if enabled, includeSummary, let latestSummary, let data = try? JSONEncoder().encode(latestSummary) {
            // 健康摘要只写入本机缓存，不参与个人偏好备份。
            try? data.write(to: Self.summaryCache, options: [.atomic, .completeFileProtection])
        } else {
            try? FileManager.default.removeItem(at: Self.summaryCache)
        }
    }

    private func finishScheduling() {
        busy = false
        if refreshQueued {
            refreshQueued = false
            Task { await refresh() }
        }
    }

    func requestSummary() {
        summaryRequested = true
    }

    func takeSummaryRequest() -> Bool {
        guard summaryRequested else { return false }
        summaryRequested = false
        return true
    }

    private func setEnabled(_ value: Bool) {
        defaults.set(value, forKey: Self.enabledKey)
        enabled = value
    }

    private func saveMinute(_ value: Int) {
        defaults.set(value, forKey: Self.timeKey)
        minuteOfDay = value
    }

    private var genericBody: String {
        L10n.text("打开 PodsStats 查看聆听时长、次数与音量。")
    }

    /// 摘要通知仅安排一次非重复触发，后续日期自动切换为通用提醒，避免连续多日未打开 App 时反复发送过期历史摘要。
    private func makeRequests(_ minute: Int, now: Date = Date()) -> [UNNotificationRequest] {
        let hour = minute / 60
        let min = minute % 60
        if includeSummary, let latestSummary, latestSummary.isRecent {
            let calendar = Calendar.current
            if let firstFire = calendar.nextDate(
                after: now,
                matching: DateComponents(hour: hour, minute: min),
                matchingPolicy: .nextTime
            ), firstFire.timeIntervalSince(latestSummary.readAt) <= 86_400 {
                var requests: [UNNotificationRequest] = []
                for offset in 0..<Self.fallbackDays {
                    guard let fireDate = calendar.date(byAdding: .day, value: offset, to: firstFire) else { continue }
                    let content = UNMutableNotificationContent()
                    content.title = L10n.text("每日聆听总结")
                    content.body = offset == 0 ? summaryBody : genericBody
                    if offset == 0 {
                        content.userInfo = [Self.summaryContentKey: true]
                    }
                    content.sound = .default
                    let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    requests.append(UNNotificationRequest(
                        identifier: "\(Self.scheduleID).day.\(offset)",
                        content: content,
                        trigger: trigger
                    ))
                }
                if !requests.isEmpty { return requests }
            }
        }
        let content = UNMutableNotificationContent()
        content.title = L10n.text("每日聆听总结")
        content.body = genericBody
        content.sound = .default
        let time = DateComponents(hour: hour, minute: min)
        return [UNNotificationRequest(identifier: Self.scheduleID, content: content,
                                      trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: true))]
    }

    var summaryBody: String {
        guard includeSummary, let latestSummary, latestSummary.isRecent else {
            return genericBody
        }
        let date = latestSummary.readAt.formatted(.dateTime.year().month().day().hour().minute().locale(L10n.locale))
        if useAI, let insight, insightInput == ListeningReminderInsight(summary: latestSummary, locale: L10n.locale) {
            return "\(latestSummary.day) · \(L10n.format("更新于 %@", date))\nAI · \(insight)"
        }
        let duration = Fmt.hm(latestSummary.seconds)
        let sessions = latestSummary.sessions.formatted(.number.locale(L10n.locale))
        if let average = latestSummary.averageDecibels {
            let volume = average.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale)) + " dB"
            return L10n.format("记录日 %@，共 %@，%@ 次，均量 %@。读取于 %@。",
                               latestSummary.day, duration, sessions, volume, date)
        }
        return L10n.format("记录日 %@，共 %@，%@ 次。读取于 %@。",
                           latestSummary.day, duration, sessions, date)
    }

    private func matches(_ pending: [UNNotificationRequest], _ targets: [UNNotificationRequest]) -> Bool {
        let existing = pending.filter { Self.isReminderIdentifier($0.identifier) }
        guard existing.count == targets.count else { return false }
        let byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.identifier, $0) })
        return targets.allSatisfy { target in
            guard let item = byID[target.identifier] else { return false }
            return matchesSingle(item, target)
        }
    }

    private func matchesSingle(_ pending: UNNotificationRequest, _ target: UNNotificationRequest) -> Bool {
        guard pending.identifier == target.identifier,
              let current = pending.trigger as? UNCalendarNotificationTrigger,
              let expected = target.trigger as? UNCalendarNotificationTrigger else { return false }
        return current.repeats == expected.repeats
            && current.dateComponents.year == expected.dateComponents.year
            && current.dateComponents.month == expected.dateComponents.month
            && current.dateComponents.day == expected.dateComponents.day
            && current.dateComponents.hour == expected.dateComponents.hour
            && current.dateComponents.minute == expected.dateComponents.minute
            && pending.content.title == target.content.title && pending.content.body == target.content.body
            && (pending.content.userInfo[Self.summaryContentKey] as? Bool)
                == (target.content.userInfo[Self.summaryContentKey] as? Bool)
    }
}

final class ListeningReminderDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        _ = WatchSummarySync.shared
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        ListeningReminder.isReminderIdentifier(notification.request.identifier) ? [.banner, .list, .sound] : []
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard ListeningReminder.isReminderIdentifier(response.notification.request.identifier),
              response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        await ListeningReminder.shared.requestSummary()
    }
}

@MainActor
struct ListeningReminderView: View {
    @ObservedObject private var reminder = ListeningReminder.shared
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var draftMinute: Int?
    private let editorTimeZone = TimeZone(secondsFromGMT: 0)!

    var body: some View {
        Form {
            Section {
                Toggle(L10n.text("每日聆听总结"), isOn: Binding(
                    get: { reminder.enabled },
                    set: { enabled in
                        Task { await reminder.setEnabled(enabled, minute: selectedMinute) }
                    }
                ))
                DatePicker(L10n.text("提醒时间"), selection: time, displayedComponents: .hourAndMinute)
                    .environment(\.timeZone, editorTimeZone)
                Toggle(L10n.text("在通知中显示聆听摘要"), isOn: Binding(
                    get: { reminder.includeSummary },
                    set: { value in Task { await reminder.setIncludeSummary(value) } }
                ))
                if reminder.includeSummary {
                    Toggle(isOn: Binding(
                        get: { reminder.useAI },
                        set: { value in Task { await reminder.setUseAI(value) } }
                    )) {
                        Label(L10n.text("本地 AI 分析"), systemImage: "sparkles")
                    }
                }
                if selectedMinute != reminder.minuteOfDay {
                    Button(L10n.text("保存")) {
                        Task { await reminder.updateTime(selectedMinute) }
                    }
                }
            } footer: {
                Text(L10n.text("通知按本机时间发送，打开 App 后刷新聆听统计。"))
            }
            .disabled(reminder.busy)
            if reminder.enabled && reminder.includeSummary {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        if reminder.generating {
                            ProgressView(L10n.text("正在生成分析…"))
                        } else {
                            let usesAI = reminder.insight != nil
                            Label(L10n.text(usesAI ? "本地 AI 分析" : "本地统计"),
                                  systemImage: usesAI ? "sparkles" : "chart.bar.fill")
                                .foregroundStyle(ListeningTheme.accent)
                        }
                        Text(verbatim: reminder.summaryBody)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .privacySensitive()
                    }
                    .padding(.vertical, 4)
                }
            }
            if reminder.authorization == .denied {
                Section {
                    Button(L10n.text("打开通知设置")) {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    }
                } footer: {
                    Text(L10n.text("通知权限已关闭，请在系统设置中开启。"))
                }
            }
            if reminder.failed {
                Section {
                    Text(L10n.text("未能设置提醒，请稍后重试。"))
                        .foregroundStyle(ListeningTheme.warning)
                    if reminder.enabled && selectedMinute == reminder.minuteOfDay {
                        Button(L10n.text("重试")) { Task { await reminder.refresh() } }
                            .disabled(reminder.busy)
                    }
                }
            }
        }
        .navigationTitle(L10n.text("每日聆听总结"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(ListeningTheme.background)
        .task { await reminder.refresh() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { Task { await reminder.refresh() } }
        }
        .onChange(of: reminder.minuteOfDay) { _ in draftMinute = nil }
    }

    private var selectedMinute: Int { draftMinute ?? reminder.minuteOfDay }

    private var time: Binding<Date> {
        // 用固定时区编辑时分，避免夏令时切换日把不存在的时间自动向后挪。
        Binding(
            get: { Date(timeIntervalSinceReferenceDate: Double(selectedMinute) * 60) },
            set: { date in
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = editorTimeZone
                let parts = calendar.dateComponents([.hour, .minute], from: date)
                draftMinute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }
}
