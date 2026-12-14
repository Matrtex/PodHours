// 全 Apple 端 33 语本地化词典加载、语言切换与格式化入口。

import Foundation

enum L10n {
    static let languageKey = "preferences.language"
    /// 应用内「跟随系统」语言存储标记。
    static let systemLanguageCode = "system"
    /// 分享卡等子场景「跟随 App」语言存储标记。
    static let followAppLanguageCode = "app"
    static let languages: [(code: String, label: String)] = [
        ("zh-Hans", "简体中文"), ("zh-Hant", "繁體中文"), ("en", "English"),
        ("ja", "日本語"), ("ko", "한국어"), ("de", "Deutsch"), ("fr", "Français"),
        ("es", "Español"), ("pt-BR", "Português (Brasil)"), ("it", "Italiano"),
        ("ru", "Русский"), ("ar", "العربية"), ("id", "Bahasa Indonesia"),
        ("vi", "Tiếng Việt"), ("th", "ไทย"), ("tr", "Türkçe"),
        ("nl", "Nederlands"), ("pl", "Polski"), ("uk", "Українська"),
        ("hi", "हिन्दी"), ("he", "עברית"), ("ms", "Bahasa Melayu"),
        ("sv", "Svenska"), ("da", "Dansk"), ("fi", "Suomi"), ("nb", "Norsk bokmål"),
        ("cs", "Čeština"), ("el", "Ελληνικά"), ("ro", "Română"), ("hu", "Magyar"),
        ("bn", "বাংলা"), ("fa", "فارسی"), ("ur", "اردو"), ("pt-PT", "Português (Portugal)")
    ]
    private static let bundles: [String: Bundle] = Dictionary(uniqueKeysWithValues: languages.compactMap { language in
        Bundle.main.path(forResource: language.code, ofType: "lproj").flatMap(Bundle.init(path:))
            .map { (language.code, $0) }
    })

    /// 当前系统首选语言解析后的受支持语种代码。
    static var systemLanguage: String {
        Locale.preferredLanguages.lazy.compactMap(supportedLanguage).first ?? "en"
    }

    /// 持久化存储的语言选择（未设置时默认为「跟随系统」）。
    static var storedLanguage: String {
        guard let stored = UserDefaults.standard.string(forKey: languageKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !stored.isEmpty else {
            return systemLanguageCode
        }
        if stored == systemLanguageCode { return systemLanguageCode }
        return supportedLanguage(stored) ?? systemLanguageCode
    }

    /// 将选择项（含「跟随系统」「跟随 App」）解析为实际生效的具体语言代码。
    static func resolvedLanguage(_ identifier: String) -> String {
        let trimmed = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == systemLanguageCode { return systemLanguage }
        if trimmed == followAppLanguageCode { return language }
        return supportedLanguage(trimmed) ?? systemLanguage
    }

    /// 校验设置备份与偏好中的语言值是否有效。
    static func isValidStoredLanguage(_ code: String) -> Bool {
        code == systemLanguageCode || languages.contains(where: { $0.code == code })
    }

    /// 语言选择器展示名称（自动项显示本地化文案，具体语种显示原生名称）。
    static func displayName(for code: String) -> String {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == systemLanguageCode { return text("跟随系统") }
        if trimmed == followAppLanguageCode { return text("跟随 App") }
        return languages.first { $0.code == trimmed }?.label ?? trimmed
    }

    static var language: String {
        let stored = storedLanguage
        return stored == systemLanguageCode ? systemLanguage : stored
    }

    static var locale: Locale { Locale(identifier: language) }

    static func isRightToLeft(_ language: String) -> Bool {
        ["ar", "fa", "he", "ur"].contains(resolvedLanguage(language))
    }

    private static func supportedLanguage(_ identifier: String) -> String? {
        if languages.contains(where: { $0.code == identifier }) { return identifier }
        let parts = identifier.replacingOccurrences(of: "_", with: "-").lowercased().components(separatedBy: "-")
        let code = parts.first ?? ""
        switch code {
        case "zh":
            if parts.contains("hans") { return "zh-Hans" }
            return parts.contains { ["hant", "tw", "hk", "mo"].contains($0) } ? "zh-Hant" : "zh-Hans"
        case "pt":
            return parts.dropFirst().contains("pt") ? "pt-PT" : "pt-BR"
        case "iw": return "he"
        case "in": return "id"
        case "no": return "nb"
        default:
            return languages.first(where: { $0.code.lowercased() == code })?.code
        }
    }

    static func text(_ key: String, language: String = L10n.language) -> String {
        let selected = resolvedLanguage(language)
        guard selected != "zh-Hans" else { return key }
        let fallback = bundles["en"]?.localizedString(forKey: key, value: key, table: nil) ?? key
        return bundles[selected]?.localizedString(forKey: key, value: fallback, table: nil) ?? fallback
    }

    static func format(_ key: String, _ values: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: values)
    }

    static func format(_ key: String, language: String, _ values: CVarArg...) -> String {
        let resolved = resolvedLanguage(language)
        return String(format: text(key, language: resolved), locale: Locale(identifier: resolved), arguments: values)
    }
}
