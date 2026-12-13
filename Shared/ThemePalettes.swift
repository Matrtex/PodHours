import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// 液态玻璃多套配色方案（兼容全部历史存档键值）。
enum ThemeChoice: String, CaseIterable, Identifiable {
    case system, christmas
    case light, frost, sakura, lavender, mint
    case dark, ocean, plum, indigo, aurora, forest, amber, rose

    var id: Self { self }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .frost, .sakura, .lavender, .mint: return .light
        case .dark, .ocean, .plum, .indigo, .aurora, .forest, .amber, .rose, .christmas: return .dark
        }
    }

    var isLight: Bool { scheme == .light }

    var title: String {
        switch self {
        case .system: return L10n.text("跟随系统")
        case .christmas: return L10n.text("圣诞夜")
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
        }
    }

    var searchKeywords: String {
        switch self {
        case .system: return "system auto 跟随系统 默认 自动"
        case .christmas: return "christmas holiday xmas festive red gold green 圣诞 圣诞夜 圣诞节 节日"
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
        case .christmas:
            return .fixedDark(bg: 0x0a130f, surface: 0x12211a, border: 0x354d3e,
                              text: 0xfaf9f5, secondary: 0x9fbab0, accent: 0xef4b57)
        }
    }

    var previewColors: (Color, Color) {
        let p = palette
        if self == .system {
            return (Color(hex: p.lightBg), Color(hex: p.darkAccent))
        }
        return isLight
            ? (Color(hex: p.lightBg), Color(hex: p.lightAccent))
            : (Color(hex: p.darkSurface), Color(hex: p.darkAccent))
    }

    var adaptiveBackground: Color {
        let p = palette
        return Color.adaptive(light: p.lightBg, dark: p.darkBg)
    }

    static var current: ThemeChoice {
        ThemeChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.theme") ?? "") ?? .system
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

/// 带搜索栏的双色主题配色选择器弹窗（覆盖全部 14 项配色）。
struct SearchableThemePickerView: View {
    @Binding var selection: ThemeChoice
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var filteredThemes: [ThemeChoice] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ThemeChoice.allCases }
        return ThemeChoice.allCases.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || $0.searchKeywords.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredThemes) { choice in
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
                                            colors: [Color(hex: 0xef4b57), Color(hex: 0xf7c96e), Color(hex: 0x21965d), Color(hex: 0xef4b57)],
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
                                    choice == .christmas ? Color(hex: 0xf7c96e).opacity(0.65) : Color.secondary.opacity(0.35),
                                    lineWidth: 0.8
                                )
                            }
                            .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(choice.title)
                                    .foregroundStyle(.primary)
                                if let scheme = choice.scheme {
                                    Text(L10n.text(scheme == .light ? "浅色" : "深色"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if selection == choice {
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
                    .accessibilityAddTraits(selection == choice ? .isSelected : [])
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
        }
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
