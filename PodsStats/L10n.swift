import Foundation

enum L10n {
    static let languageKey = "preferences.language"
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

    static var language: String {
        if let stored = UserDefaults.standard.string(forKey: languageKey),
           let supported = supportedLanguage(stored) { return supported }
        return Locale.preferredLanguages.lazy.compactMap(supportedLanguage).first ?? "en"
    }

    static var locale: Locale { Locale(identifier: language) }

    static func isRightToLeft(_ language: String) -> Bool {
        ["ar", "fa", "he", "ur"].contains(supportedLanguage(language) ?? language)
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
        let selected = supportedLanguage(language) ?? "en"
        guard selected != "zh-Hans" else { return key }
        let fallback = bundles["en"]?.localizedString(forKey: key, value: key, table: nil) ?? key
        return bundles[selected]?.localizedString(forKey: key, value: fallback, table: nil) ?? fallback
    }

    static func format(_ key: String, _ values: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: values)
    }
}
