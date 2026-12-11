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

struct ListeningAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TodayListeningIntent(),
            phrases: ["\(.applicationName) 今天听了多久"],
            shortTitle: "今日聆听" as LocalizedStringResource?,
            systemImageName: "calendar"
        )
        AppShortcut(
            intent: WeeklyListeningIntent(),
            phrases: ["\(.applicationName) 最近七天听了多久"],
            shortTitle: "近七天聆听" as LocalizedStringResource?,
            systemImageName: "chart.bar"
        )
    }
}

private enum ListeningShortcutSnapshot {
    static func current() throws -> ListeningSnapshot {
        // 缓存的日历分桶按写入时的时区生成，跨日或切换时区后需要重新统计。
        let today = StatsEngine().calendar.startOfDay(for: Date())
        guard let snapshot = ListeningSnapshot.load(), snapshot.day == today else {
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

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .refreshRequired:
            "请先打开 PodsStats 刷新聆听记录。"
        case .shortHistory:
            "请在 PodsStats 将健康记录读取范围设为近 7 天或更长，再刷新聆听记录。"
        }
    }
}
