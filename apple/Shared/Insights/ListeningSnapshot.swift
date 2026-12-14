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
    var avgDb: Double? = nil
    var dailyAvgDb: [Double]? = nil
    var monthSeconds: Double? = nil
    var monthActiveDays: Int? = nil
    var monthDailySeconds: [Double]? = nil
    var featuredHeadphoneID: String? = nil

    static let group = "group.com.erdong97.podsstats"
    static let watchHeadphoneLimit = 12
    static let widgetStyleKey = "preferences.widgetStyle"
    static let appThemeKey = "preferences.appTheme"
    static let widgetBgModeKey = "preferences.widgetBgMode"
    static let widgetBgColorHexKey = "preferences.widgetBgColorHex"
    static let widgetTextShadowKey = "preferences.widgetTextShadow"
    static let featuredHeadphoneKey = "preferences.widgetFeaturedHeadphoneID"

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

    /// 小组件背景模式：default / color / photo。
    static func saveWidgetBackground(mode: String, colorHex: String? = nil, textShadow: Bool? = nil) {
        let defaults = UserDefaults(suiteName: group)
        defaults?.set(mode, forKey: widgetBgModeKey)
        if let colorHex { defaults?.set(colorHex, forKey: widgetBgColorHexKey) }
        if let textShadow { defaults?.set(textShadow, forKey: widgetTextShadowKey) }
    }

    static func loadWidgetBackgroundMode() -> String {
        UserDefaults(suiteName: group)?.string(forKey: widgetBgModeKey) ?? "default"
    }

    static func loadWidgetBackgroundColorHex() -> String {
        UserDefaults(suiteName: group)?.string(forKey: widgetBgColorHexKey) ?? "1E3A5F"
    }

    static func loadWidgetTextShadow() -> Bool {
        UserDefaults(suiteName: group)?.bool(forKey: widgetTextShadowKey) ?? false
    }

    static func saveFeaturedHeadphoneID(_ id: String) {
        UserDefaults(suiteName: group)?.set(id, forKey: featuredHeadphoneKey)
    }

    static func loadFeaturedHeadphoneID() -> String {
        UserDefaults(suiteName: group)?.string(forKey: featuredHeadphoneKey) ?? ""
    }

    static var widgetPhotoURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("WidgetBackgroundPhoto.jpg")
    }

    static func saveWidgetPhotoData(_ data: Data?) {
        guard let url = widgetPhotoURL else { return }
        if let data {
            try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    static func loadWidgetPhotoData() -> Data? {
        guard let url = widgetPhotoURL else { return nil }
        return try? Data(contentsOf: url)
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
        var monthSeconds: Double? = nil
        var iconName: String? = nil
        var accentHex: String? = nil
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
    let timelineRing: String
    let timelineBars: String
    let timelineList: String
    let monthOverview: String
    let featuredDevice: String
    let avgVolume: String
    let refresh: String
    let mostUsed: String

    init(language: String) {
        today = L10n.text("今日聆听", language: language)
        week = L10n.text("近 7 天", language: language)
        total = L10n.text("累计聆听", language: language)
        hours = L10n.text("当日时段", language: language)
        timelineRing = L10n.text("今日圆表", language: language)
        timelineBars = L10n.text("今日柱图", language: language)
        timelineList = L10n.text("今日列表", language: language)
        monthOverview = L10n.text("本月留声", language: language)
        featuredDevice = L10n.text("自选耳机", language: language)
        avgVolume = L10n.text("平均音量", language: language)
        refresh = L10n.text("请先在 iPhone 刷新记录", language: language)
        mostUsed = L10n.text("最常用", language: language)
    }
}
