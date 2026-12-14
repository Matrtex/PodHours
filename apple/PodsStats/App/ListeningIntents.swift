// Siri 与快捷指令 AppIntents（今日/近 7 天时长、佩戴次数与主力耳机查询）。

import AppIntents
import Foundation

struct TodayListeningIntent: AppIntent {
    static let title: LocalizedStringResource = "查询今日聆听时长"
    static let description: IntentDescription? = IntentDescription("从上次刷新保存的记录读取今天的聆听时长，以秒为单位返回。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let seconds = try ListeningShortcutSnapshot.current().todaySeconds
        let duration = try ListeningShortcutSnapshot.formatted(seconds)
        return .result(value: seconds, dialog: "今天的聆听时长为 \(duration)。")
    }
}

struct WeeklyListeningIntent: AppIntent {
    static let title: LocalizedStringResource = "查询近七天聆听时长"
    static let description: IntentDescription? = IntentDescription("从上次刷新保存的记录读取含今天在内的近七天聆听时长，以秒为单位返回。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let snapshot = try ListeningShortcutSnapshot.current()
        let settings = UserDefaults.standard
        let window = settings.integer(forKey: "preferences.healthHistoryDays")
        if settings.string(forKey: "preferences.source") != ReportSource.imported.rawValue,
           (1..<7).contains(window) {
            throw ListeningShortcutError.shortHistory
        }
        guard snapshot.dailySeconds.count == 7 else { throw ListeningShortcutError.refreshRequired }
        let seconds = snapshot.dailySeconds.reduce(0, +)
        let duration = try ListeningShortcutSnapshot.formatted(seconds)
        return .result(value: seconds, dialog: "近七天的聆听时长为 \(duration)。")
    }
}

struct TodaySessionsIntent: AppIntent {
    static let title: LocalizedStringResource = "查询今日佩戴次数"
    static let description: IntentDescription? = IntentDescription("从上次刷新保存的记录读取今天的佩戴次数。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let sessions = try ListeningShortcutSnapshot.current().sessions
        return .result(value: sessions, dialog: "今天佩戴了 \(sessions) 次。")
    }
}

struct ListeningGoalProgressIntent: AppIntent {
    static let title: LocalizedStringResource = "查询今日目标进度"
    static let description: IntentDescription? = IntentDescription("返回今天聆听时长占每日目标的比例，范围为 0 到 1。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let snapshot = try ListeningShortcutSnapshot.current()
        guard let minutes = snapshot.dailyGoalMinutes, minutes > 0 else {
            throw ListeningShortcutError.goalUnavailable
        }
        let progress = min(snapshot.todaySeconds / Double(minutes * 60), 1)
        let percentage = Int((progress * 100).rounded())
        return .result(value: progress, dialog: "今天已完成目标的 \(percentage)%。")
    }
}

struct TotalListeningIntent: AppIntent {
    static let title: LocalizedStringResource = "查询累计聆听时长"
    static let description: IntentDescription? = IntentDescription("从上次刷新保存的记录读取累计聆听时长，以秒为单位返回。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<Double> & ProvidesDialog {
        let seconds = try ListeningShortcutSnapshot.stored().totalSeconds
        let duration = try ListeningShortcutSnapshot.formatted(seconds)
        return .result(value: seconds, dialog: "累计聆听时长为 \(duration)。")
    }
}

struct MostUsedHeadphoneIntent: AppIntent {
    static let title: LocalizedStringResource = "查询今日最常用耳机"
    static let description: IntentDescription? = IntentDescription("返回上次刷新记录中今天聆听时长最长的耳机名称。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let snapshot = try ListeningShortcutSnapshot.current()
        guard let headphone = snapshot.headphones?
            .filter({ $0.todaySeconds > 0 })
            .max(by: { $0.todaySeconds < $1.todaySeconds }) else {
            throw ListeningShortcutError.noHeadphone
        }
        return .result(value: headphone.name, dialog: "今天最常用的是 \(headphone.name)。")
    }
}

struct LastListeningRefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "查询聆听数据更新时间"
    static let description: IntentDescription? = IntentDescription("返回上次保存聆听数据的本机时间。")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresLocalDeviceAuthentication

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let snapshot = try ListeningShortcutSnapshot.stored()
        guard let updatedAt = snapshot.updatedAt else {
            throw ListeningShortcutError.refreshRequired
        }
        let text = updatedAt.formatted(date: .abbreviated, time: .shortened)
        return .result(value: text, dialog: "聆听数据更新于 \(text)。")
    }
}

struct ListeningAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TodayListeningIntent(),
            phrases: ["\(.applicationName) 今天听了多久"],
            shortTitle: LocalizedStringResource("今日聆听"),
            systemImageName: "calendar"
        )
        AppShortcut(
            intent: WeeklyListeningIntent(),
            phrases: ["\(.applicationName) 最近七天听了多久"],
            shortTitle: LocalizedStringResource("近七天聆听"),
            systemImageName: "chart.bar"
        )
        AppShortcut(
            intent: TodaySessionsIntent(),
            phrases: ["\(.applicationName) 今天听了几次"],
            shortTitle: LocalizedStringResource("今日佩戴次数"),
            systemImageName: "repeat"
        )
        AppShortcut(
            intent: ListeningGoalProgressIntent(),
            phrases: ["\(.applicationName) 今天完成目标了吗"],
            shortTitle: LocalizedStringResource("今日目标进度"),
            systemImageName: "target"
        )
        AppShortcut(
            intent: TotalListeningIntent(),
            phrases: ["\(.applicationName) 一共听了多久"],
            shortTitle: LocalizedStringResource("累计聆听"),
            systemImageName: "infinity"
        )
        AppShortcut(
            intent: MostUsedHeadphoneIntent(),
            phrases: ["\(.applicationName) 今天最常用哪副耳机"],
            shortTitle: LocalizedStringResource("今日最常用耳机"),
            systemImageName: "headphones"
        )
        AppShortcut(
            intent: LastListeningRefreshIntent(),
            phrases: ["\(.applicationName) 什么时候更新了聆听数据"],
            shortTitle: LocalizedStringResource("数据更新时间"),
            systemImageName: "clock"
        )
    }
}

private enum ListeningShortcutSnapshot {
    static func stored() throws -> ListeningSnapshot {
        guard let snapshot = ListeningSnapshot.load() else {
            throw ListeningShortcutError.refreshRequired
        }
        return snapshot
    }

    static func current() throws -> ListeningSnapshot {
        // 缓存的日历分桶按写入时的时区生成，跨日或切换时区后需要重新统计。
        let today = StatsEngine().calendar.startOfDay(for: Date())
        guard let snapshot = try? stored(), snapshot.day == today else {
            throw ListeningShortcutError.refreshRequired
        }
        return snapshot
    }

    static func formatted(_ seconds: Double) throws -> String {
        guard seconds.isFinite, seconds >= 0 else { throw ListeningShortcutError.refreshRequired }
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .full
        guard let duration = formatter.string(from: seconds) else {
            throw ListeningShortcutError.refreshRequired
        }
        return duration
    }
}

private enum ListeningShortcutError: Error, CustomLocalizedStringResourceConvertible {
    case refreshRequired
    case shortHistory
    case goalUnavailable
    case noHeadphone

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .refreshRequired:
            "请先打开 PodsStats 刷新聆听记录。"
        case .shortHistory:
            "请在 PodsStats 将健康记录读取范围设为近 7 天或更长，再刷新聆听记录。"
        case .goalUnavailable:
            "请在 PodsStats 设置每日聆听目标，再刷新聆听记录。"
        case .noHeadphone:
            "今天没有可用的耳机聆听记录。"
        }
    }
}
