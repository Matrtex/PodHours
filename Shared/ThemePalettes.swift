import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// 液态玻璃多套常规配色方案与全球 15 大节日自动配色体系（兼容全部历史存档键值与 Web 端统一标识）。
enum ThemeChoice: String, CaseIterable, Identifiable {
    case system
    case light, frost, sakura, lavender, mint
    case dark, ocean, plum, indigo, aurora, forest, amber, rose
    // 全球节日主题（与 Web 端 Theme ID 完全一致）
    case christmas, newyear, orthodox, spring, valentine, lantern
    case stpatrick, sakurafest, easter, musicday, duanwu, midautumn
    case halloween, thanksgiving, eid

    static let autoHolidayKey = "preferences.autoHolidayTheme"

    static let regularCases: [ThemeChoice] = [
        .system,
        .light, .frost, .sakura, .lavender, .mint,
        .dark, .ocean, .plum, .indigo, .aurora, .forest, .amber, .rose
    ]

    static let festivalCases: [ThemeChoice] = [
        .christmas, .newyear, .orthodox, .spring, .valentine, .lantern,
        .stpatrick, .sakurafest, .easter, .musicday, .duanwu, .midautumn,
        .halloween, .thanksgiving, .eid
    ]

    var id: Self { self }

    var isFestival: Bool { Self.festivalCases.contains(self) }

    /// 仅常规主题及冰雪气候节日（圣诞夜 / 跨年 / 东正冬星）展示霜花与顶部积雪。
    var isWintry: Bool {
        !isFestival || self == .christmas || self == .newyear || self == .orthodox
    }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .frost, .sakura, .lavender, .mint: return .light
        default: return .dark
        }
    }

    var isLight: Bool { scheme == .light }

    var title: String {
        switch self {
        case .system: return L10n.text("跟随系统")
        case .light: return L10n.text("极光白")
        case .frost: return L10n.text("冰川蓝")
        case .sakura: return L10n.text("樱花雾")
        case .lavender: return L10n.text("薰衣草")
        case .mint: return L10n.text("薄荷冰")
        case .dark: return L10n.text("石墨黑")
        case .ocean: return L10n.text("深海蓝")
        case .plum: return L10n.text("暮色紫")
        case .indigo: return L10n.text("午夜靛")
        case .aurora: return L10n.text("极光墨")
        case .forest: return L10n.text("松林绿")
        case .amber: return L10n.text("琥珀金")
        case .rose: return L10n.text("玫瑰夜")
        case .christmas: return L10n.text("圣诞夜")
        case .newyear: return L10n.text("元旦跨年")
        case .orthodox: return L10n.text("冬日星夜")
        case .spring: return L10n.text("农历春节")
        case .valentine: return L10n.text("情人节 / 七夕")
        case .lantern: return L10n.text("元宵灯会")
        case .stpatrick: return L10n.text("圣帕特里克节")
        case .sakurafest: return L10n.text("樱花花见季")
        case .easter: return L10n.text("复活节 / 地球日")
        case .musicday: return L10n.text("国际音乐日")
        case .duanwu: return L10n.text("端午节")
        case .midautumn: return L10n.text("中秋节")
        case .halloween: return L10n.text("万圣夜")
        case .thanksgiving: return L10n.text("感恩节")
        case .eid: return L10n.text("开斋 · 星月夜")
        }
    }

    var searchKeywords: String {
        switch self {
        case .system: return "system auto 跟随系统 默认 自动"
        case .light: return "white light aurora 极光白 浅色 白色 亮"
        case .frost: return "frost ice blue light 冰川蓝 浅色 雪 蓝"
        case .sakura: return "sakura pink rose light 樱花雾 浅色 粉色"
        case .lavender: return "lavender purple violet light 薰衣草 浅色 紫色"
        case .mint: return "mint cyan green light 薄荷冰 浅色 绿色"
        case .dark: return "dark graphite black 石墨黑 深色 暗黑"
        case .ocean: return "ocean deep sea blue dark 深海蓝 深色 蓝色"
        case .plum: return "plum twilight purple dark 暮色紫 深色 紫色"
        case .indigo: return "indigo midnight blue dark 午夜靛 深色 靛蓝"
        case .aurora: return "aurora northern lights dark 极光墨 深色 极光"
        case .forest: return "forest pine emerald green dark 松林绿 深色 绿色"
        case .amber: return "amber gold warm orange dark 琥珀金 深色 金色"
        case .rose: return "rose burgundy pink dark 玫瑰夜 深色 玫红"
        case .christmas: return "christmas holiday xmas tree festive red gold green 圣诞 圣诞夜 圣诞节 圣诞树 节日"
        case .newyear: return "new year eve fireworks countdown 元旦 跨年 新年"
        case .orthodox: return "orthodox winter star 东正圣诞 冬日星夜 极光"
        case .spring: return "spring festival lunar new year 春节 农历新年 除夕 灯笼"
        case .valentine: return "valentine qixi romance love heart rose 情人节 七夕"
        case .lantern: return "lantern festival yuanxiao 元宵灯会 花灯"
        case .stpatrick: return "st patrick ireland clover shamrock 圣帕特里克节 四叶草"
        case .sakurafest: return "sakura hanami cherry blossom spring 樱花花见季 樱花节"
        case .easter: return "easter earth day egg spring 复活节 地球日"
        case .musicday: return "world music day fete musique 国际音乐日 音乐节"
        case .duanwu: return "dragon boat duanwu zongzi 端午节 龙舟"
        case .midautumn: return "mid autumn mooncake chuseok 中秋节 赏月"
        case .halloween: return "halloween pumpkin spooky 万圣夜 万圣节 南瓜"
        case .thanksgiving: return "thanksgiving autumn maple harvest 感恩节 枫叶"
        case .eid: return "eid fitr adha crescent star 开斋节 古尔邦节 星月夜"
        }
    }

    struct Palette {
        let lightBg: UInt32
        let darkBg: UInt32
        let lightSurface: UInt32
        let darkSurface: UInt32
        let lightBorder: UInt32
        let darkBorder: UInt32
        let lightText: UInt32
        let darkText: UInt32
        let lightSecondary: UInt32
        let darkSecondary: UInt32
        let lightAccent: UInt32
        let darkAccent: UInt32

        static func fixedLight(bg: UInt32, surface: UInt32, border: UInt32,
                               text: UInt32, secondary: UInt32, accent: UInt32) -> Palette {
            Palette(lightBg: bg, darkBg: bg, lightSurface: surface, darkSurface: surface,
                    lightBorder: border, darkBorder: border, lightText: text, darkText: text,
                    lightSecondary: secondary, darkSecondary: secondary, lightAccent: accent, darkAccent: accent)
        }

        static func fixedDark(bg: UInt32, surface: UInt32, border: UInt32,
                              text: UInt32, secondary: UInt32, accent: UInt32) -> Palette {
            Palette(lightBg: bg, darkBg: bg, lightSurface: surface, darkSurface: surface,
                    lightBorder: border, darkBorder: border, lightText: text, darkText: text,
                    lightSecondary: secondary, darkSecondary: secondary, lightAccent: accent, darkAccent: accent)
        }
    }

    var palette: Palette {
        switch self {
        case .system, .light, .dark:
            return Palette(
                lightBg: 0xeef3f6, darkBg: 0x0b0f14,
                lightSurface: 0xffffff, darkSurface: 0x161b22,
                lightBorder: 0xd4dde2, darkBorder: 0x2d3540,
                lightText: 0x101f22, darkText: 0xf3f6fa,
                lightSecondary: 0x4b5e63, darkSecondary: 0x9aa7b8,
                lightAccent: 0x087a69,
                darkAccent: 0x7ce8d3
            )
        case .aurora:
            return .fixedDark(bg: 0x0b1224, surface: 0x142036, border: 0x344963,
                              text: 0xf1fbff, secondary: 0xa7bcd3, accent: 0x78edd3)
        case .frost:
            return .fixedLight(bg: 0xebf3fb, surface: 0xffffff, border: 0xc8ddf2,
                               text: 0x0f2030, secondary: 0x486178, accent: 0x0f76d4)
        case .sakura:
            return .fixedLight(bg: 0xfbf1f5, surface: 0xffffff, border: 0xefd0dc,
                               text: 0x2a141d, secondary: 0x6f4c5a, accent: 0xc53b6e)
        case .lavender:
            return .fixedLight(bg: 0xf4effa, surface: 0xffffff, border: 0xdcd0ee,
                               text: 0x1c132b, secondary: 0x5a4c73, accent: 0x6b42ad)
        case .mint:
            return .fixedLight(bg: 0xecf6f2, surface: 0xffffff, border: 0xc6e4d9,
                               text: 0x0e241e, secondary: 0x45655c, accent: 0x0b7e64)
        case .ocean:
            return .fixedDark(bg: 0x08121a, surface: 0x11212d, border: 0x28455c,
                              text: 0xf1f7fc, secondary: 0x95b2c9, accent: 0x7fd4ff)
        case .plum:
            return .fixedDark(bg: 0x140e18, surface: 0x221728, border: 0x463052,
                              text: 0xf9f3fc, secondary: 0xc3a8cf, accent: 0xf1b8e6)
        case .indigo:
            return .fixedDark(bg: 0x0b1024, surface: 0x161d3a, border: 0x3b487d,
                              text: 0xf2f3ff, secondary: 0xb5bfe6, accent: 0x9cb0ff)
        case .forest:
            return .fixedDark(bg: 0x091511, surface: 0x11241c, border: 0x274d3d,
                              text: 0xf0faf4, secondary: 0x94bfa8, accent: 0x74e6aa)
        case .amber:
            return .fixedDark(bg: 0x16100a, surface: 0x261b12, border: 0x4d3724,
                              text: 0xfcf6ee, secondary: 0xc4ab8d, accent: 0xffbe5c)
        case .rose:
            return .fixedDark(bg: 0x190c14, surface: 0x2b1523, border: 0x542944,
                              text: 0xfdf2f8, secondary: 0xcda1ba, accent: 0xff8ec0)
        // 圣诞夜：深松林暗夜 + 高级炉火香槟暖金文本/图标 + 绯红松绿辉光
        case .christmas:
            return .fixedDark(bg: 0x07140e, surface: 0x0d2016, border: 0x4b5c3e,
                              text: 0xfcfaf4, secondary: 0xafc4b6, accent: 0xf4c85b)
        case .newyear:
            return .fixedDark(bg: 0x090b16, surface: 0x101428, border: 0x4a436e,
                              text: 0xfaf9f6, secondary: 0xb9c0db, accent: 0xfbd36a)
        case .orthodox:
            return .fixedDark(bg: 0x08101c, surface: 0x0f1c30, border: 0x385275,
                              text: 0xf7fbff, secondary: 0xaec5de, accent: 0x9ed0ff)
        case .spring:
            return .fixedDark(bg: 0x170609, surface: 0x22090d, border: 0x6b2824,
                              text: 0xfff9f2, secondary: 0xdfb9b2, accent: 0xffd166)
        case .valentine:
            return .fixedDark(bg: 0x170811, surface: 0x220d1a, border: 0x61284a,
                              text: 0xfff7fa, secondary: 0xdfb5cc, accent: 0xff99be)
        case .lantern:
            return .fixedDark(bg: 0x110b1c, surface: 0x191029, border: 0x4f3466,
                              text: 0xfcf8f5, secondary: 0xcbbadd, accent: 0xffbf69)
        case .stpatrick:
            return .fixedDark(bg: 0x06150c, surface: 0x0d2216, border: 0x2a5c3d,
                              text: 0xf5fcf7, secondary: 0xa4cfb4, accent: 0x5fe896)
        case .sakurafest:
            return .fixedDark(bg: 0x150c16, surface: 0x1f1120, border: 0x5c345a,
                              text: 0xfff9fc, secondary: 0xddc0d2, accent: 0xffadc9)
        case .easter:
            return .fixedDark(bg: 0x0c141a, surface: 0x131e26, border: 0x31545c,
                              text: 0xf7fcfb, secondary: 0xaec9c8, accent: 0x8ee8c8)
        case .musicday:
            return .fixedDark(bg: 0x0d0a1a, surface: 0x141028, border: 0x453b75,
                              text: 0xfaf9ff, secondary: 0xbcb7db, accent: 0x7ce8d3)
        case .duanwu:
            return .fixedDark(bg: 0x071612, surface: 0x0e241d, border: 0x285a49,
                              text: 0xf3fbf8, secondary: 0xa3cbbd, accent: 0x6ceab4)
        case .midautumn:
            return .fixedDark(bg: 0x08111d, surface: 0x0f1b30, border: 0x3f4e6b,
                              text: 0xfaf9f5, secondary: 0xb5c3db, accent: 0xf7d674)
        case .halloween:
            return .fixedDark(bg: 0x100918, surface: 0x190e26, border: 0x543862,
                              text: 0xfcf7f2, secondary: 0xcbbfd9, accent: 0xffa447)
        case .thanksgiving:
            return .fixedDark(bg: 0x170e07, surface: 0x22140a, border: 0x5e3c20,
                              text: 0xfcf8f2, secondary: 0xd9bfaa, accent: 0xf6be5a)
        case .eid:
            return .fixedDark(bg: 0x061412, surface: 0x0c201b, border: 0x2c5c4b,
                              text: 0xfbfaf5, secondary: 0xa8cbc0, accent: 0xf4cc62)
        }
    }

    /// 节日第二装饰光泽色，供弥散背景光晕与高光边缘点亮氛围。
    var festivalSecondaryGlow: Color {
        switch self {
        case .christmas, .spring: return Color(hex: 0xd82030)
        case .newyear, .musicday: return Color(hex: 0x6f85ff)
        case .orthodox: return Color(hex: 0xf2ce7e)
        case .valentine, .sakurafest: return Color(hex: 0xd6367c)
        case .lantern, .halloween: return Color(hex: 0xff822e)
        case .stpatrick, .duanwu, .eid: return Color(hex: 0x22ba78)
        case .easter: return Color(hex: 0xf7d27a)
        case .midautumn: return Color(hex: 0x4d8be0)
        case .thanksgiving: return Color(hex: 0xd95626)
        default: return Color(hex: 0x2d58b2)
        }
    }

    var previewColors: (Color, Color) {
        let p = palette
        if self == .system {
            return (Color(hex: p.lightBg), Color(hex: p.darkAccent))
        }
        if isFestival {
            return (festivalSecondaryGlow, Color(hex: p.darkAccent))
        }
        return isLight
            ? (Color(hex: p.lightBg), Color(hex: p.lightAccent))
            : (Color(hex: p.darkSurface), Color(hex: p.darkAccent))
    }

    var adaptiveBackground: Color {
        let p = palette
        return Color.adaptive(light: p.lightBg, dark: p.darkBg)
    }

    static var autoHolidayEnabled: Bool {
        UserDefaults.standard.object(forKey: autoHolidayKey) as? Bool ?? true
    }

    /// 结合自动节日开关解析今日实际生效的主题配色。
    var resolvedEffective: ThemeChoice {
        guard self == .system else { return self }
        if Self.autoHolidayEnabled, let fest = Self.automaticFestival() {
            return fest
        }
        return .system
    }

    static var current: ThemeChoice {
        let raw = UserDefaults.standard.string(forKey: "preferences.theme") ?? ""
        return (ThemeChoice(rawValue: raw) ?? .system).resolvedEffective
    }

    /// 离线按公历、中国农历、伊斯兰历与 Meeus 复活节公式自动计算当天对应的全球节日主题。
    static func automaticFestival(on date: Date = Date()) -> ThemeChoice? {
        let greg = Calendar(identifier: .gregorian)
        let comps = greg.dateComponents([.year, .month, .day, .weekday], from: date)
        guard let year = comps.year, let month = comps.month, let day = comps.day else { return nil }
        let weekday = comps.weekday ?? 0 // 1 = Sun, 5 = Thu

        if month == 12 && (24...26).contains(day) { return .christmas }
        if (month == 12 && day == 31) || (month == 1 && day <= 2) { return .newyear }
        if month == 1 && (day == 6 || day == 7) { return .orthodox }
        if (month == 10 && day == 31) || (month == 11 && day == 1) { return .halloween }
        if month == 6 && day == 21 { return .musicday }
        if month == 3 && day == 17 { return .stpatrick }
        if month == 2 && day == 14 { return .valentine }

        let (em, ed) = easterSunday(year: year)
        if (month == em && (day == ed || day == ed + 1)) || (month == 4 && day == 22) {
            return .easter
        }
        if month == 11 && weekday == 5 && (22...28).contains(day) {
            return .thanksgiving
        }

        let chinese = Calendar(identifier: .chinese)
        if let lc = chineseMonthDay(calendar: chinese, on: date), !lc.isLeap {
            if lc.month == 1 && lc.day == 15 { return .lantern }
            if lc.month == 1 && (1...7).contains(lc.day) { return .spring }
            if let tomorrow = greg.date(byAdding: .day, value: 1, to: date),
               let tc = chineseMonthDay(calendar: chinese, on: tomorrow),
               !tc.isLeap && tc.month == 1 && tc.day == 1 {
                return .spring
            }
            if lc.month == 5 && lc.day == 5 { return .duanwu }
            if lc.month == 7 && lc.day == 7 { return .valentine }
            if lc.month == 8 && lc.day == 15 { return .midautumn }
        }

        if (month == 3 && day >= 28) || (month == 4 && day <= 5) {
            return .sakurafest
        }

        let islamic = Calendar(identifier: .islamicUmmAlQura)
        let ic = islamic.dateComponents([.month, .day], from: date)
        if let im = ic.month, let iday = ic.day {
            if (im == 10 && iday <= 3) || (im == 12 && (10...12).contains(iday)) {
                return .eid
            }
        }
        return nil
    }

    /// 兼容 iOS 16 的中国农历月/日/闰月读取：若上一农历月月末与当前月份编号相同即为闰月。
    private static func chineseMonthDay(calendar chinese: Calendar, on date: Date) -> (month: Int, day: Int, isLeap: Bool)? {
        if #available(iOS 17, macOS 14, watchOS 10, visionOS 1, *) {
            let comps = chinese.dateComponents([.month, .day, .isLeapMonth], from: date)
            guard let m = comps.month, let d = comps.day else { return nil }
            return (m, d, comps.isLeapMonth ?? false)
        }
        let comps = chinese.dateComponents([.month, .day], from: date)
        guard let m = comps.month, let d = comps.day else { return nil }
        let prevEnd = chinese.date(byAdding: .day, value: -d, to: date)
        let isLeap = prevEnd.map { chinese.component(.month, from: $0) == m } ?? false
        return (m, d, isLeap)
    }

    private static func easterSunday(year: Int) -> (Int, Int) {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = ((h + l - 7 * m + 114) % 31) + 1
        return (month, day)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xff) / 255.0,
            green: Double((hex >> 8) & 0xff) / 255.0,
            blue: Double(hex & 0xff) / 255.0
        )
    }

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xff) / 255.0,
                           green: CGFloat((hex >> 8) & 0xff) / 255.0,
                           blue: CGFloat(hex & 0xff) / 255.0, alpha: 1)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(red: CGFloat((hex >> 16) & 0xff) / 255.0,
                           green: CGFloat((hex >> 8) & 0xff) / 255.0,
                           blue: CGFloat(hex & 0xff) / 255.0, alpha: 1)
        })
        #else
        return Color(hex: dark)
        #endif
    }
}

/// 带搜索栏、常规分组与「全球节日」二级折叠区（含自动日期切换）的主题配色选择器弹窗。
struct SearchableThemePickerView: View {
    @Binding var selection: ThemeChoice
    @Environment(\.dismiss) private var dismiss
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHoliday = true
    @State private var query = ""
    @State private var holidayExpanded = false

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func matches(_ choice: ThemeChoice) -> Bool {
        guard !trimmedQuery.isEmpty else { return true }
        return choice.title.localizedCaseInsensitiveContains(trimmedQuery)
            || choice.searchKeywords.localizedCaseInsensitiveContains(trimmedQuery)
    }

    private var filteredRegular: [ThemeChoice] {
        ThemeChoice.regularCases.filter(matches)
    }

    private var filteredFestivals: [ThemeChoice] {
        ThemeChoice.festivalCases.filter(matches)
    }

    private var todayHoliday: ThemeChoice? {
        ThemeChoice.automaticFestival()
    }

    var body: some View {
        let effectiveToday = todayHoliday
        let isSearching = !trimmedQuery.isEmpty
        let expandHolidays = isSearching ? !filteredFestivals.isEmpty : holidayExpanded
        NavigationStack {
            List {
                if !filteredRegular.isEmpty {
                    Section {
                        ForEach(filteredRegular) { choice in
                            themeRow(choice, todayHoliday: effectiveToday)
                        }
                    }
                }
                if !filteredFestivals.isEmpty || !isSearching {
                    Section {
                        DisclosureGroup(
                            isExpanded: Binding(
                                get: { expandHolidays },
                                set: { holidayExpanded = $0 }
                            )
                        ) {
                            Toggle(isOn: $autoHoliday) {
                                Label(L10n.text("按节日日期自动切换"), systemImage: "calendar.badge.clock")
                            }
                            .tint(Color.accentColor)
                            if let effectiveToday, autoHoliday {
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(effectiveToday.previewColors.1)
                                        .frame(width: 8, height: 8)
                                        .accessibilityHidden(true)
                                    Text(effectiveToday.title)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            ForEach(filteredFestivals) { choice in
                                themeRow(choice, todayHoliday: effectiveToday)
                            }
                        } label: {
                            HStack {
                                Label(L10n.text("全球节日主题"), systemImage: "sparkles")
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                if let effectiveToday, autoHoliday {
                                    Text(effectiveToday.title)
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.accentColor.opacity(0.16), in: Capsule())
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索配色"))
            .navigationTitle(L10n.text("主题"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
            .onAppear {
                if selection.isFestival { holidayExpanded = true }
            }
        }
    }

    @ViewBuilder
    private func themeRow(_ choice: ThemeChoice, todayHoliday: ThemeChoice?) -> some View {
        let isSelected = selection == choice
            || (selection == .system && autoHoliday && todayHoliday == choice)
        Button {
            selection = choice
            dismiss()
        } label: {
            HStack(spacing: 12) {
                let colors = choice.previewColors
                Group {
                    if choice == .christmas {
                        Circle()
                            .fill(AngularGradient(
                                colors: [Color(hex: 0xc92030), Color(hex: 0xf4c85b), Color(hex: 0x1b7f4d), Color(hex: 0xc92030)],
                                center: .center
                            ))
                    } else {
                        Circle()
                            .fill(LinearGradient(colors: [colors.0, colors.1],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .frame(width: 24, height: 24)
                .overlay {
                    Circle().strokeBorder(
                        choice.isFestival ? colors.1.opacity(0.65) : Color.secondary.opacity(0.35),
                        lineWidth: 0.8
                    )
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.title)
                        .foregroundStyle(.primary)
                    if choice == .system, let todayHoliday, autoHoliday {
                        Text(todayHoliday.title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if let scheme = choice.scheme, !choice.isFestival {
                        Text(L10n.text(scheme == .light ? "浅色" : "深色"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.title)
        .accessibilityValue(L10n.text(choice.scheme.map { $0 == .light ? "浅色" : "深色" } ?? "跟随系统"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 带搜索栏的全球多语言选择器弹窗（仅以地球图标示入口，支持中/英/原名与代码检索）。
struct SearchableLanguagePickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private static let searchHints: [String: String] = [
        "zh-Hans": "simplified chinese 汉语 中文 cn",
        "zh-Hant": "traditional chinese 繁体 中文 tw hk",
        "en": "english 英文 英语 us uk",
        "ja": "japanese 日文 日语 jp",
        "ko": "korean 韩文 韩语 朝鲜语 kr",
        "fr": "french 法文 法语",
        "de": "german 德文 德语",
        "es": "spanish 西班牙文 西班牙语",
        "pt-BR": "portuguese 葡萄牙文 葡萄牙语 brazil",
        "ru": "russian 俄文 俄语",
        "ar": "arabic 阿拉伯文 阿拉伯语"
    ]

    private var filteredLanguages: [(code: String, label: String)] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return L10n.languages }
        return L10n.languages.filter { item in
            item.label.localizedCaseInsensitiveContains(trimmed)
                || item.code.localizedCaseInsensitiveContains(trimmed)
                || (Self.searchHints[item.code]?.localizedCaseInsensitiveContains(trimmed) == true)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredLanguages, id: \.code) { language in
                    Button {
                        selection = language.code
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.label)
                                    .foregroundStyle(.primary)
                                Text(language.code)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selection == language.code {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(language.label)
                    .accessibilityValue(language.code)
                    .accessibilityAddTraits(selection == language.code ? .isSelected : [])
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索语言"))
            .navigationTitle(L10n.text("语言"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
    }
}
