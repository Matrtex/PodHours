// Apple Watch 伴侣端主入口：融合配对 iPhone 摘要与手表本地只读健康数据。

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

@main
struct PodsStatsWatchApp: App {
    @StateObject private var sync = WatchSummarySync.shared
    @StateObject private var watchHealth = WatchHealthReader.shared
    @StateObject private var appLock = AppLock()
    @StateObject private var releaseHistory = AppReleaseHistory()

    init() {
        WatchSummarySync.shared.localSnapshotProvider = { WatchHealthReader.shared.localSnapshot }
    }

    var body: some Scene {
        WindowGroup {
            let activeLanguage = L10n.resolvedLanguage(
                ListeningSnapshot.selectPreferred(phone: sync.summary, watchLocal: watchHealth.localSnapshot)?.language ?? L10n.language
            )
            AppLockGate(lock: appLock) {
                TimelineView(.everyMinute) { context in
                    let merged = ListeningSnapshot.selectPreferred(
                        phone: sync.summary,
                        watchLocal: watchHealth.localSnapshot,
                        now: context.date
                    )
                    WatchListeningView(snapshot: merged, now: context.date, requestStatus: sync.requestStatus,
                                       onRequest: { sync.requestSummary() },
                                       watchHealth: watchHealth,
                                       releaseHistory: releaseHistory)
                }
            }
            .environment(\.locale, Locale(identifier: activeLanguage))
            .environment(\.layoutDirection, L10n.isRightToLeft(activeLanguage) ? .rightToLeft : .leftToRight)
        }
    }
}

private struct WatchHolidayStyle {
    let id: String
    let titleKey: String
    let symbol: String
    let bgTop: Color
    let bgBottom: Color
    let accent: Color
    let highlight: Color

    static let all: [String: WatchHolidayStyle] = [
        "christmas": WatchHolidayStyle(id: "christmas", titleKey: "圣诞夜", symbol: "sparkles",
                                       bgTop: Color(red: 0.03, green: 0.13, blue: 0.08), bgBottom: Color(red: 0.17, green: 0.04, blue: 0.07),
                                       accent: Color(red: 0.94, green: 0.25, blue: 0.30), highlight: Color(red: 0.97, green: 0.79, blue: 0.43)),
        "newyear": WatchHolidayStyle(id: "newyear", titleKey: "元旦跨年", symbol: "fireworks",
                                     bgTop: Color(red: 0.04, green: 0.06, blue: 0.14), bgBottom: Color(red: 0.12, green: 0.07, blue: 0.22),
                                     accent: Color(red: 0.96, green: 0.78, blue: 0.36), highlight: Color(red: 0.96, green: 0.78, blue: 0.36)),
        "orthodox": WatchHolidayStyle(id: "orthodox", titleKey: "冬日星夜", symbol: "sparkle",
                                      bgTop: Color(red: 0.04, green: 0.11, blue: 0.20), bgBottom: Color(red: 0.06, green: 0.07, blue: 0.16),
                                      accent: Color(red: 0.49, green: 0.80, blue: 0.99), highlight: Color(red: 0.95, green: 0.79, blue: 0.44)),
        "spring": WatchHolidayStyle(id: "spring", titleKey: "农历春节", symbol: "flame.fill",
                                    bgTop: Color(red: 0.14, green: 0.02, blue: 0.04), bgBottom: Color(red: 0.20, green: 0.05, blue: 0.03),
                                    accent: Color(red: 0.96, green: 0.30, blue: 0.28), highlight: Color(red: 0.98, green: 0.78, blue: 0.31)),
        "valentine": WatchHolidayStyle(id: "valentine", titleKey: "情人节 / 七夕", symbol: "heart.fill",
                                       bgTop: Color(red: 0.16, green: 0.05, blue: 0.10), bgBottom: Color(red: 0.12, green: 0.04, blue: 0.09),
                                       accent: Color(red: 0.98, green: 0.44, blue: 0.62), highlight: Color(red: 1.0, green: 0.70, blue: 0.78)),
        "lantern": WatchHolidayStyle(id: "lantern", titleKey: "元宵灯会", symbol: "sun.max.fill",
                                     bgTop: Color(red: 0.15, green: 0.06, blue: 0.04), bgBottom: Color(red: 0.12, green: 0.03, blue: 0.06),
                                     accent: Color(red: 0.98, green: 0.62, blue: 0.28), highlight: Color(red: 1.0, green: 0.85, blue: 0.44)),
        "stpatrick": WatchHolidayStyle(id: "stpatrick", titleKey: "圣帕特里克节", symbol: "leaf.fill",
                                       bgTop: Color(red: 0.02, green: 0.12, blue: 0.07), bgBottom: Color(red: 0.04, green: 0.16, blue: 0.09),
                                       accent: Color(red: 0.24, green: 0.85, blue: 0.52), highlight: Color(red: 0.95, green: 0.81, blue: 0.38)),
        "sakurafest": WatchHolidayStyle(id: "sakurafest", titleKey: "樱花花见季", symbol: "camera.macro",
                                        bgTop: Color(red: 0.14, green: 0.08, blue: 0.13), bgBottom: Color(red: 0.18, green: 0.10, blue: 0.15),
                                        accent: Color(red: 0.98, green: 0.62, blue: 0.76), highlight: Color(red: 1.0, green: 0.84, blue: 0.90)),
        "easter": WatchHolidayStyle(id: "easter", titleKey: "复活节 / 地球日", symbol: "globe.americas.fill",
                                    bgTop: Color(red: 0.10, green: 0.09, blue: 0.18), bgBottom: Color(red: 0.07, green: 0.14, blue: 0.16),
                                    accent: Color(red: 0.68, green: 0.56, blue: 0.98), highlight: Color(red: 0.42, green: 0.86, blue: 0.78)),
        "musicday": WatchHolidayStyle(id: "musicday", titleKey: "国际音乐日", symbol: "music.note.list",
                                      bgTop: Color(red: 0.05, green: 0.07, blue: 0.19), bgBottom: Color(red: 0.14, green: 0.05, blue: 0.18),
                                      accent: Color(red: 0.38, green: 0.74, blue: 1.0), highlight: Color(red: 0.94, green: 0.45, blue: 0.96)),
        "duanwu": WatchHolidayStyle(id: "duanwu", titleKey: "端午节", symbol: "water.waves",
                                    bgTop: Color(red: 0.02, green: 0.11, blue: 0.11), bgBottom: Color(red: 0.04, green: 0.15, blue: 0.13),
                                    accent: Color(red: 0.22, green: 0.82, blue: 0.68), highlight: Color(red: 0.62, green: 0.90, blue: 0.54)),
        "midautumn": WatchHolidayStyle(id: "midautumn", titleKey: "中秋节", symbol: "moon.stars.fill",
                                       bgTop: Color(red: 0.04, green: 0.08, blue: 0.17), bgBottom: Color(red: 0.09, green: 0.09, blue: 0.19),
                                       accent: Color(red: 0.97, green: 0.80, blue: 0.38), highlight: Color(red: 0.78, green: 0.86, blue: 1.0)),
        "halloween": WatchHolidayStyle(id: "halloween", titleKey: "万圣夜", symbol: "moonphase.waning.gibbous",
                                       bgTop: Color(red: 0.10, green: 0.05, blue: 0.13), bgBottom: Color(red: 0.16, green: 0.06, blue: 0.03),
                                       accent: Color(red: 0.98, green: 0.52, blue: 0.18), highlight: Color(red: 0.74, green: 0.44, blue: 0.96)),
        "thanksgiving": WatchHolidayStyle(id: "thanksgiving", titleKey: "感恩节", symbol: "leaf.arrow.triangle.circlepath",
                                          bgTop: Color(red: 0.14, green: 0.07, blue: 0.04), bgBottom: Color(red: 0.17, green: 0.10, blue: 0.04),
                                          accent: Color(red: 0.92, green: 0.54, blue: 0.22), highlight: Color(red: 0.96, green: 0.77, blue: 0.36)),
        "eid": WatchHolidayStyle(id: "eid", titleKey: "开斋 · 星月夜", symbol: "moon.and.stars.fill",
                                 bgTop: Color(red: 0.02, green: 0.12, blue: 0.09), bgBottom: Color(red: 0.05, green: 0.14, blue: 0.12),
                                 accent: Color(red: 0.95, green: 0.78, blue: 0.36), highlight: Color(red: 0.22, green: 0.78, blue: 0.58)),
    ]

    /// 离线公历/农历/伊斯兰历节日推算（无需与 iPhone 实时联动亦可自动识别当天节日）。
    static func detect(on date: Date = Date()) -> String? {
        let cal = Calendar(identifier: .gregorian)
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        let year = cal.component(.year, from: date)

        if month == 12 && (24...26).contains(day) { return "christmas" }
        if (month == 12 && day == 31) || (month == 1 && (1...2).contains(day)) { return "newyear" }
        if month == 1 && (6...7).contains(day) { return "orthodox" }
        if (month == 10 && day == 31) || (month == 11 && day == 1) { return "halloween" }
        if month == 6 && day == 21 { return "musicday" }
        if month == 3 && day == 17 { return "stpatrick" }
        if month == 2 && day == 14 { return "valentine" }

        // 与 ThemePalettes.automaticFestival 保持逐日一致的复活节/地球日、感恩节、农历与樱花季规则。
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let eMonth = (h + l - 7 * m + 114) / 31
        let eDay = ((h + l - 7 * m + 114) % 31) + 1
        if (month == eMonth && (day == eDay || day == eDay + 1)) || (month == 4 && day == 22) {
            return "easter"
        }
        let weekday = cal.component(.weekday, from: date)
        if month == 11 && weekday == 5 && (22...28).contains(day) {
            return "thanksgiving"
        }

        // 农历节日
        let cnCal = Calendar(identifier: .chinese)
        if let cur = chineseMonthDay(cnCal, on: date), !cur.isLeap {
            if cur.month == 1 && cur.day == 15 { return "lantern" }
            if cur.month == 1 && (1...7).contains(cur.day) { return "spring" }
            if let tomorrow = cal.date(byAdding: .day, value: 1, to: date),
               let next = chineseMonthDay(cnCal, on: tomorrow),
               !next.isLeap && next.month == 1 && next.day == 1 {
                return "spring"
            }
            if cur.month == 5 && cur.day == 5 { return "duanwu" }
            if cur.month == 7 && cur.day == 7 { return "valentine" }
            if cur.month == 8 && cur.day == 15 { return "midautumn" }
        }

        if (month == 3 && day >= 28) || (month == 4 && day <= 5) { return "sakurafest" }

        // 伊斯兰乌姆库拉历开斋节 / 古尔邦节
        let islCal = Calendar(identifier: .islamicUmmAlQura)
        let iMonth = islCal.component(.month, from: date)
        let iDay = islCal.component(.day, from: date)
        if (iMonth == 10 && (1...3).contains(iDay)) || (iMonth == 12 && (10...12).contains(iDay)) {
            return "eid"
        }
        return nil
    }

    private static func chineseMonthDay(_ cnCal: Calendar, on date: Date) -> (month: Int, day: Int, isLeap: Bool)? {
        if #available(watchOS 10, *) {
            let c = cnCal.dateComponents([.month, .day, .isLeapMonth], from: date)
            guard let m = c.month, let d = c.day else { return nil }
            return (m, d, c.isLeapMonth ?? false)
        }
        let c = cnCal.dateComponents([.month, .day], from: date)
        guard let m = c.month, let d = c.day else { return nil }
        let prev = cnCal.date(byAdding: .day, value: -d, to: date)
        let isLeap = prev.map { cnCal.component(.month, from: $0) == m } ?? false
        return (m, d, isLeap)
    }
}

private struct WatchChristmasTreeIcon: View {
    private static let artwork: UIImage? = {
        guard let url = Bundle.main.url(forResource: "christmas-tree", withExtension: "png") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()

    var body: some View {
        Group {
            if let artwork = Self.artwork {
                Image(uiImage: artwork)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(systemName: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(red: 0.97, green: 0.79, blue: 0.43))
            }
        }
        .frame(width: 20, height: 22)
    }
}

private struct WatchListeningView: View {
    let snapshot: ListeningSnapshot?
    let now: Date
    let requestStatus: WatchSummarySync.RequestStatus
    let onRequest: () -> Void
    @ObservedObject var watchHealth: WatchHealthReader
    @ObservedObject var releaseHistory: AppReleaseHistory
    @AppStorage("watch.themeMode") private var watchThemeMode = "follow"
    @AppStorage(ReleaseHistoryDefaults.autoCheckUpdatesKey) private var autoCheckUpdates = true
    @State private var updateMessage: String?
    @State private var checkingUpdate = false
    @AppStorage(DisplayInsetsPreferences.autoKey) private var autoInsets = true
    @AppStorage(DisplayInsetsPreferences.topKey) private var insetTop = 0.0
    @AppStorage(DisplayInsetsPreferences.bottomKey) private var insetBottom = 0.0
    @AppStorage(DisplayInsetsPreferences.sideKey) private var insetSide = 0.0
    @AppStorage(DisplayInsetsPreferences.cornerKey) private var insetCorner = 0.0

    private var watchBezelMargin: CGFloat {
        let extra = DisplayInsetsPreferences.resolveContentPadding(
            baseHorizontal: 0, baseTop: 0, baseBottom: 0, systemInsets: EdgeInsets(),
            auto: autoInsets, top: insetTop, bottom: insetBottom, side: insetSide, corner: insetCorner
        )
        return min(12, max(autoInsets ? 3 : 0, extra.leading * 0.35))
    }

    private var language: String { L10n.resolvedLanguage(snapshot?.language ?? L10n.language) }
    private var locale: Locale { Locale(identifier: language) }
    private var activeHoliday: WatchHolidayStyle? {
        if watchThemeMode == "christmas" { return WatchHolidayStyle.all["christmas"] }
        if watchThemeMode == "default" { return nil }
        if let raw = snapshot?.themeRaw, let fest = WatchHolidayStyle.all[raw] {
            return fest
        }
        // 严格遵循 iPhone 同步的自动节日开关；关闭后即便主题为 system 也不擅自启用节日配色。
        if snapshot?.autoHolidayEnabled == false {
            return nil
        }
        if snapshot?.themeRaw == nil || snapshot?.themeRaw == "system",
           let detected = WatchHolidayStyle.detect(on: now) {
            return WatchHolidayStyle.all[detected]
        }
        return nil
    }
    private var primaryTint: Color {
        activeHoliday?.accent ?? .teal
    }
    private var highlightTint: Color {
        activeHoliday?.highlight ?? .teal
    }

    private var text: ListeningWidgetCopy {
        ListeningWidgetCopy(language: language)
    }

    var body: some View {
        NavigationStack {
            List {
                if let holiday = activeHoliday {
                    HStack(spacing: 8) {
                        if holiday.id == "christmas" {
                            WatchChristmasTreeIcon()
                        } else {
                            Image(systemName: holiday.symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(holiday.highlight)
                        }
                        Text(localized(holiday.titleKey))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(holiday.highlight)
                    }
                    .accessibilityElement(children: .combine)
                }
                if let snapshot {
                    dashboard(snapshot)
                } else {
                    Label(text.refresh, systemImage: "iphone")
                        .font(.footnote)
                }
                Section {
                    NavigationLink {
                        WatchTodayPage(snapshot: snapshot, now: now, language: language, accent: primaryTint, highlight: highlightTint)
                    } label: {
                        Label(localized("今日详情"), systemImage: "sun.max")
                    }
                    NavigationLink {
                        WatchWeekPage(snapshot: snapshot, now: now, language: language, accent: primaryTint, highlight: highlightTint)
                    } label: {
                        Label(localized("近 7 天（4 视图）"), systemImage: "chart.bar.xaxis")
                    }
                    NavigationLink {
                        WatchDevicesPage(snapshot: snapshot, now: now, language: language, highlight: highlightTint)
                    } label: {
                        Label(localized("耳机（7/30/全部）"), systemImage: "headphones")
                    }
                    Button {
                        Task { await watchHealth.refresh(language: language) }
                    } label: {
                        Label(localized(watchHealth.isReading ? "正在读取健康…" : "读取手表健康记录"), systemImage: "heart.text.square")
                    }
                    .disabled(watchHealth.isReading)
                    if let msg = watchHealth.statusMessage {
                        Text(msg).font(.caption2).foregroundStyle(.secondary)
                    }
                }
                syncControls
                if let snapshot, let headphones = snapshot.headphones, !headphones.isEmpty {
                    Section(localized("设备")) {
                        ForEach(headphones) { device in
                            deviceLink(device, snapshot: snapshot)
                        }
                        if let totalCount = snapshot.totalHeadphoneCount, totalCount > headphones.count {
                            Text(String(format: localized("仅显示前 %lld 台设备（共 %lld 台）"),
                                        locale: locale, Int64(headphones.count), Int64(totalCount)))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .privacySensitive()
                }
                Section {
                    Button {
                        switch watchThemeMode {
                        case "follow": watchThemeMode = "christmas"
                        case "christmas": watchThemeMode = "default"
                        default: watchThemeMode = "follow"
                        }
                    } label: {
                        let valueText = watchThemeMode == "follow"
                            ? (activeHoliday.map { localized($0.titleKey) } ?? localized("跟随系统"))
                            : localized(watchThemeMode == "christmas" ? "圣诞夜" : "默认")
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(localized("主题"))
                                Text(valueText)
                                    .font(.caption2)
                                    .foregroundStyle(activeHoliday != nil ? highlightTint : .secondary)
                            }
                        } icon: {
                            Image(systemName: activeHoliday?.symbol ?? "paintpalette")
                                .foregroundStyle(activeHoliday != nil ? highlightTint : .primary)
                        }
                    }
                    .accessibilityLabel(localized("主题"))
                    .accessibilityValue(activeHoliday.map { localized($0.titleKey) } ?? localized("跟随系统"))
                    .accessibilityAddTraits(activeHoliday != nil ? .isSelected : [])
                    NavigationLink {
                        HeadphoneChecksView()
                    } label: {
                        Label(localized("耳机工具"), systemImage: "headphones")
                    }
                    Button {
                        let current = DisplayInsetsPreferences.matchingPreset(
                            auto: autoInsets, top: insetTop, bottom: insetBottom, side: insetSide, corner: insetCorner
                        ) ?? .standard
                        let next: DisplayInsetPreset = current == .standard ? .deepCorners : (current == .deepCorners ? .compact : .standard)
                        let c = next.config
                        autoInsets = c.auto
                        insetTop = c.top
                        insetBottom = c.bottom
                        insetSide = c.side
                        insetCorner = c.corner
                    } label: {
                        let current = DisplayInsetsPreferences.matchingPreset(
                            auto: autoInsets, top: insetTop, bottom: insetBottom, side: insetSide, corner: insetCorner
                        ) ?? .standard
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(localized("异形屏与边距"))
                                Text(localized(current == .deepCorners ? "大 R 角 / 曲面" : (current == .compact ? "紧凑贴边" : "标准")))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "rectangle.dashed")
                        }
                    }
                    NavigationLink {
                        AppLockSettings()
                    } label: {
                        Label(localized("应用锁"), systemImage: "lock.shield")
                    }
                    Button {
                        guard !checkingUpdate else { return }
                        checkingUpdate = true
                        Task {
                            let outcome = await releaseHistory.checkForUpdatesManually(language: language)
                            checkingUpdate = false
                            switch outcome {
                            case .updateAvailable(let ver, _, _, _, _):
                                updateMessage = formatted("发现新版本 v%@", ver)
                            case .upToDate(let ver, _):
                                updateMessage = formatted("已是最新 v%@", ver)
                            case .failed:
                                updateMessage = localized("检查更新失败")
                            }
                        }
                    } label: {
                        Label(localized(checkingUpdate ? "正在检查更新…" : "检查更新"), systemImage: "arrow.down.circle")
                    }
                    .disabled(checkingUpdate)
                    if let updateMessage {
                        Text(updateMessage)
                            .font(.caption2)
                            .foregroundStyle(highlightTint)
                    }
                    Toggle(localized("进入 App 自动检查更新"), isOn: $autoCheckUpdates)
                    NavigationLink {
                        WatchReleaseHistoryView(language: language, history: releaseHistory)
                    } label: {
                        Label(localized("更新日志"), systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink {
                        WatchPrivacyPolicyView(language: language)
                    } label: {
                        Label(localized("隐私声明"), systemImage: "hand.raised.square")
                    }
                }
            }
            .task { await releaseHistory.refreshIfAutoEnabled() }
            .lineLimit(nil)
            .padding(.horizontal, watchBezelMargin)
            .navigationTitle("PodsStats")
            .scrollContentBackground(activeHoliday != nil ? .hidden : .visible)
            .background {
                if let holiday = activeHoliday {
                    LinearGradient(
                        colors: [holiday.bgTop, holiday.bgBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()
                }
            }
        }
        .tint(primaryTint)
        .environment(\.locale, locale)
        .environment(\.layoutDirection, L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder
    private func dashboard(_ snapshot: ListeningSnapshot) -> some View {
        let today = snapshot.includesToday(now)
        VStack(alignment: .leading, spacing: 8) {
            summary(text.today, today ? snapshot.todaySeconds : nil)
            if today, let goal = snapshot.dailyGoalMinutes, goal > 0 {
                let target = Double(goal) * 60
                ProgressView(value: min(snapshot.todaySeconds, target), total: target) {
                    Text(localized("每日时长目标")).font(.caption2)
                } currentValueLabel: {
                    Text(duration(target))
                }
                .tint(highlightTint)
            }
        }
        .privacySensitive()
        weekSummary(snapshot.dailySeconds, snapshot: snapshot)
        if let updatedAt = snapshot.updatedAt {
            let date = updatedAt.formatted(.dateTime.year().month(.abbreviated).day().hour().minute().locale(locale))
            Label(formatted("更新于 %@", date), systemImage: "clock")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func deviceLink(_ device: ListeningSnapshot.Headphone, snapshot: ListeningSnapshot) -> some View {
        NavigationLink {
            let totalTitle = snapshot.coverageDays.map {
                String(format: localized("近 %lld 天累计"), locale: locale, Int64($0))
            } ?? text.total
            List {
                summary(text.today, snapshot.includesToday(now) ? device.todaySeconds : nil)
                    .privacySensitive()
                weekSummary(device.dailySeconds ?? [], snapshot: snapshot)
                summary(totalTitle, device.totalSeconds)
                    .privacySensitive()
            }
            .navigationTitle(device.name)
        } label: {
            Label(device.name, systemImage: device.iconName ?? "headphones")
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
        }
    }

    @ViewBuilder
    private func weekSummary(_ days: [Double], snapshot: ListeningSnapshot) -> some View {
        if !days.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                summary(text.week, days.reduce(0, +))
                if !snapshot.includesToday(now) {
                    let date = snapshot.day.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
                    Text(formatted("截至 %@", date)).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .privacySensitive()
        }
    }

    @ViewBuilder
    private var syncControls: some View {
        Button(action: onRequest) {
            Label(localized(requestStatus == .syncing ? "正在同步…" : "立即同步"),
                  systemImage: "arrow.triangle.2.circlepath")
        }
        .disabled(requestStatus == .syncing)
        switch requestStatus {
        case .synced: status("已同步", symbol: "checkmark.circle")
        case .unavailable: status("无法连接 iPhone", symbol: "iphone.slash")
        case .failed: status("同步失败，请在 iPhone 上打开 PodsStats 后重试。", symbol: "exclamationmark.circle")
        case .idle, .syncing: EmptyView()
        }
    }

    private func status(_ key: String, symbol: String) -> some View {
        Label(localized(key), systemImage: symbol)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func summary(_ title: String, _ seconds: Double?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(seconds.map(duration) ?? "—").font(.headline.monospacedDigit()).minimumScaleFactor(0.65)
        }
        .accessibilityElement(children: .combine)
    }

    private func duration(_ seconds: Double) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.allowedUnits = seconds < 60 ? [.second] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? "—"
    }

    private func localized(_ key: String) -> String { L10n.text(key, language: language) }

    private func formatted(_ key: String, _ value: String) -> String {
        String(format: localized(key), locale: locale, value)
    }
}

private struct WatchReleaseHistoryView: View {
    let language: String
    @ObservedObject var history: AppReleaseHistory

    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t("当前安装版本"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("PodsStats v\(history.installedVersion)")
                        .font(.headline.monospacedDigit())
                }
                if let available = history.available {
                    Text(String(format: t("新版本 %@ 可用"), locale: Locale(identifier: language), available.version))
                        .font(.caption2)
                        .foregroundStyle(.teal)
                }
                Button {
                    Task { await history.refresh(force: true) }
                } label: {
                    Label(t(history.loading ? "正在检查…" : "检查更新"), systemImage: "arrow.clockwise")
                }
                .disabled(history.loading)
            }

            ForEach(history.mergedEntries(language: language)) { entry in
                Section {
                    Text(entry.title)
                        .font(.caption.weight(.semibold))
                    ForEach(Array(entry.bullets.enumerated()), id: \.offset) { _, bullet in
                        Text("• \(bullet)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    HStack(spacing: 6) {
                        Text("v\(entry.version)")
                        if entry.isCurrent {
                            Text(t("当前版本"))
                                .foregroundStyle(.teal)
                        }
                    }
                }
            }
        }
        .lineLimit(nil)
        .navigationTitle(t("更新日志"))
        .task { await history.refresh() }
    }
}
