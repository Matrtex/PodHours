// 主应用、小组件与 Apple Watch 共享的轻量聆听快照模型。

import Foundation

struct ListeningSnapshot: Codable {
    let day: Date
    let todaySeconds: Double
    let dailySeconds: [Double]
    let hourlySeconds: [Double]
    let totalSeconds: Double
    let sessions: Int
    let language: String
    var headphones: [Headphone]? = nil
    var updatedAt: Date? = nil
    var dailyGoalMinutes: Int? = nil
    var themeRaw: String? = nil

    static let group = "group.com.erdong97.podsstats"
    static let watchHeadphoneLimit = 12
    static let widgetStyleKey = "preferences.widgetStyle"
    static let appThemeKey = "preferences.appTheme"

    static func saveWidgetStyle(_ style: String) {
        UserDefaults(suiteName: group)?.set(style, forKey: widgetStyleKey)
    }

    static func loadWidgetStyle() -> String {
        UserDefaults(suiteName: group)?.string(forKey: widgetStyleKey) ?? "followApp"
    }

    static func saveAppTheme(_ theme: String) {
        UserDefaults(suiteName: group)?.set(theme, forKey: appThemeKey)
    }

    static func loadAppTheme() -> String {
        UserDefaults(suiteName: group)?.string(forKey: appThemeKey) ?? "system"
    }

    func includesToday(_ date: Date) -> Bool {
        Calendar(identifier: .gregorian).isDate(day, inSameDayAs: date)
    }

    struct Headphone: Codable, Identifiable {
        let id: String
        let name: String
        let todaySeconds: Double
        let totalSeconds: Double
        // 从最早一天到快照当天，旧版或未读取完整周期的快照可以省略。
        var dailySeconds: [Double]? = nil
        var iconName: String? = nil
    }

    private static var storage: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("ListeningSnapshot.json")
    }

    static func load() -> ListeningSnapshot? {
        guard let url = storage, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    func save() throws {
        guard let url = Self.storage else { return }
        try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func clear() throws {
        guard let url = storage, FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }
}

struct ListeningWidgetCopy {
    let today: String
    let week: String
    let total: String
    let hours: String
    let refresh: String
    let mostUsed: String

    init(language: String) {
        today = L10n.text("今日聆听", language: language)
        week = L10n.text("近 7 天", language: language)
        total = L10n.text("累计聆听", language: language)
        hours = L10n.text("当日时段", language: language)
        refresh = L10n.text("请先在 iPhone 刷新记录", language: language)
        mostUsed = L10n.text("最常用", language: language)
    }
}
