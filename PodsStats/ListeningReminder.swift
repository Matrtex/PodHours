import SwiftUI
import UIKit
import UserNotifications

@MainActor
final class ListeningReminder: ObservableObject {
    static let shared = ListeningReminder()
    private static let scheduleID = "podsstats.daily-listening-reminder"
    private static let enabledKey = "preferences.listeningReminder.enabled"
    private static let timeKey = "preferences.listeningReminder.minuteOfDay"

    @Published private(set) var enabled: Bool
    @Published private(set) var minuteOfDay: Int
    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined
    @Published private(set) var busy = false
    @Published private(set) var failed = false
    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard

    private init() {
        let defaults = UserDefaults.standard
        let storedMinute = defaults.object(forKey: Self.timeKey) as? Int ?? 20 * 60
        enabled = defaults.bool(forKey: Self.enabledKey)
        minuteOfDay = (0..<1440).contains(storedMinute) ? storedMinute : 20 * 60
    }

    private var canSchedule: Bool {
        authorization == .authorized || authorization == .provisional || authorization == .ephemeral
    }

    func refresh() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }

        authorization = await center.notificationSettings().authorizationStatus
        guard enabled, canSchedule else { return }
        let pending = await center.pendingNotificationRequests()
        let request = makeRequest(minuteOfDay)
        failed = false
        if pending.contains(where: { matches($0, request) }) { return }
        do {
            try await center.add(request)
        } catch {
            failed = true
        }
    }

    func setEnabled(_ value: Bool, minute: Int) async {
        guard !busy else { return }
        busy = true
        failed = false
        defer { busy = false }
        guard value else {
            center.removePendingNotificationRequests(withIdentifiers: [Self.scheduleID])
            setEnabled(false)
            return
        }

        do {
            authorization = await center.notificationSettings().authorizationStatus
            if authorization == .notDetermined {
                _ = try await center.requestAuthorization(options: [.alert, .sound])
                authorization = await center.notificationSettings().authorizationStatus
            }
            guard canSchedule else { return }
            try await center.add(makeRequest(minute))
            saveMinute(minute)
            setEnabled(true)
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

    private func setEnabled(_ value: Bool) {
        defaults.set(value, forKey: Self.enabledKey)
        enabled = value
    }

    private func saveMinute(_ value: Int) {
        defaults.set(value, forKey: Self.timeKey)
        minuteOfDay = value
    }

    private func makeRequest(_ minute: Int) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = L10n.text("聆听提醒")
        content.body = L10n.text("查看今天的聆听时长与音量统计。")
        content.sound = .default
        // 只指定本地时分，让系统随设备时区执行每日计划。
        let time = DateComponents(hour: minute / 60, minute: minute % 60)
        return UNNotificationRequest(identifier: Self.scheduleID, content: content,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: true))
    }

    private func matches(_ pending: UNNotificationRequest, _ target: UNNotificationRequest) -> Bool {
        guard pending.identifier == target.identifier,
              let current = pending.trigger as? UNCalendarNotificationTrigger,
              let expected = target.trigger as? UNCalendarNotificationTrigger else { return false }
        return current.repeats && current.dateComponents.hour == expected.dateComponents.hour
            && current.dateComponents.minute == expected.dateComponents.minute
            && pending.content.title == target.content.title && pending.content.body == target.content.body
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
                Toggle(L10n.text("每日提醒"), isOn: Binding(
                    get: { reminder.enabled },
                    set: { enabled in
                        Task { await reminder.setEnabled(enabled, minute: selectedMinute) }
                    }
                ))
                DatePicker(L10n.text("提醒时间"), selection: time, displayedComponents: .hourAndMinute)
                    .environment(\.timeZone, editorTimeZone)
                if selectedMinute != reminder.minuteOfDay {
                    Button(L10n.text("保存")) {
                        Task { await reminder.updateTime(selectedMinute) }
                    }
                }
            }
            .disabled(reminder.busy)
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
        .navigationTitle(L10n.text("聆听提醒"))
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
