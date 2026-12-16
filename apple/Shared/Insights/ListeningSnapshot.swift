// 主应用、小组件与 Apple Watch 共享的轻量聆听快照模型。

import Foundation

struct ListeningSnapshot: Codable {
    enum Source: String, Codable {
        case phone
        case watchLocal
    }

    enum StorageError: LocalizedError {
        case unavailableContainer

        var errorDescription: String? {
            L10n.text("无法访问共享数据容器，摘要保存失败。")
        }
    }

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
    var autoHolidayEnabled: Bool? = nil
    var avgDb: Double? = nil
    var todayAvgDb: Double? = nil
    var weekAvgDb: Double? = nil
    var dailyAvgDb: [Double]? = nil
    var monthSeconds: Double? = nil
    var monthActiveDays: Int? = nil
    var monthDailySeconds: [Double]? = nil
    var last30DaysSeconds: Double? = nil
    var coverageDays: Int? = nil
    var totalHeadphoneCount: Int? = nil
    var featuredHeadphoneID: String? = nil
    var source: Source? = nil

    static let group = "group.com.erdong97.podsstats"
    static let watchHeadphoneLimit = 12
    static let widgetStyleKey = "preferences.widgetStyle"
    static let appThemeKey = "preferences.appTheme"
    static let widgetBgModeKey = "preferences.widgetBgMode"
    static let widgetBgColorHexKey = "preferences.widgetBgColorHex"
    static let widgetTextShadowKey = "preferences.widgetTextShadow"
    static let featuredHeadphoneKey = "preferences.widgetFeaturedHeadphoneID"
    static let widgetPrivacyLockedKey = "privacy.appLock.widgetLocked"

    static func saveWidgetPrivacyLocked(_ locked: Bool) {
        UserDefaults(suiteName: group)?.set(locked, forKey: widgetPrivacyLockedKey)
    }

    static func isWidgetPrivacyLocked() -> Bool {
        UserDefaults(suiteName: group)?.bool(forKey: widgetPrivacyLockedKey) ?? false
    }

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

    /// 按日期鲜活度、更新时间与覆盖范围在手机摘要和手表本地摘要间择优，防止过期手机摘要压制最新手表数据。
    static func selectPreferred(phone: ListeningSnapshot?, watchLocal: ListeningSnapshot?, now: Date = Date()) -> ListeningSnapshot? {
        switch (phone, watchLocal) {
        case (let p?, nil):
            return p
        case (nil, let w?):
            return w
        case (nil, nil):
            return nil
        case (let p?, let w?):
            let phoneToday = p.includesToday(now)
            let watchToday = w.includesToday(now)
            if phoneToday != watchToday {
                return watchToday ? w : p
            }
            let cal = Calendar(identifier: .gregorian)
            let pDay = cal.startOfDay(for: p.day)
            let wDay = cal.startOfDay(for: w.day)
            if pDay != wDay {
                return wDay > pDay ? w : p
            }
            let pUpdated = p.updatedAt ?? p.day
            let wUpdated = w.updatedAt ?? w.day
            // 若手表本地数据比手机摘要新超过 60 秒，优先展示更新鲜的手表本地统计；否则优先覆盖更完整的手机摘要。
            if wUpdated.timeIntervalSince(pUpdated) > 60 {
                return w
            }
            return p
        }
    }

    struct Headphone: Codable, Identifiable {
        let id: String
        let name: String
        let todaySeconds: Double
        let totalSeconds: Double
        // 从最早一天到快照当天，旧版或未读取完整周期的快照可以省略。
        var dailySeconds: [Double]? = nil
        var monthSeconds: Double? = nil
        var last30DaysSeconds: Double? = nil
        var iconName: String? = nil
        var accentHex: String? = nil
    }

    private static func containerURL(filename: String) -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent(filename)
    }

    private static var storage: URL? {
        containerURL(filename: "ListeningSnapshot.json")
    }

    static func load(filename: String = "ListeningSnapshot.json") -> ListeningSnapshot? {
        guard let url = containerURL(filename: filename), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    func save(filename: String = "ListeningSnapshot.json") throws {
        guard let url = Self.containerURL(filename: filename) else {
            throw StorageError.unavailableContainer
        }
        try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func clear(filename: String = "ListeningSnapshot.json") throws {
        guard let url = containerURL(filename: filename) else {
            throw StorageError.unavailableContainer
        }
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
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
