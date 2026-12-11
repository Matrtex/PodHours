import SwiftUI
import UniformTypeIdentifiers

enum L10n {
    static let languageKey = "preferences.language"

    static var language: String {
        UserDefaults.standard.string(forKey: languageKey) ?? (Locale.preferredLanguages.first?.hasPrefix("zh") == true ? "zh-Hans" : "en")
    }

    static var locale: Locale { Locale(identifier: language) }

    static func text(_ key: String, language: String = L10n.language) -> String {
        guard language == "en", let url = Bundle.main.url(forResource: "en", withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func format(_ key: String, _ values: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: values)
    }
}

enum ThemeChoice: String, CaseIterable, Identifiable {
    case system, light, dark, lavender
    var id: Self { self }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .lavender: return .light
        case .dark: return .dark
        }
    }

    var title: String {
        switch self {
        case .system: return L10n.text("跟随系统")
        case .light: return L10n.text("浅色")
        case .dark: return L10n.text("深色")
        case .lavender: return L10n.text("暮紫")
        }
    }
}

@MainActor
final class Preferences: ObservableObject {
    @Published var language = L10n.language {
        didSet { UserDefaults.standard.set(language, forKey: L10n.languageKey) }
    }
    @Published var theme = ThemeChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.theme") ?? "") ?? .light {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "preferences.theme") }
    }
    @Published var dailyLimit = UserDefaults.standard.integer(forKey: "preferences.dailyLimit") {
        didSet { UserDefaults.standard.set(dailyLimit, forKey: "preferences.dailyLimit") }
    }
    @Published private var models = UserDefaults.standard.dictionary(forKey: "preferences.models") as? [String: String] ?? [:]

    func model(for device: DeviceStats) -> String? {
        models[device.id] ?? HeadphoneModel.identify(device.model)
    }

    func override(for device: DeviceStats) -> String {
        models[device.id, default: ""]
    }

    func setModel(_ name: String, for device: DeviceStats) {
        models[device.id] = name.isEmpty ? nil : name
        UserDefaults.standard.set(models, forKey: "preferences.models")
    }

    func name(for device: DeviceStats) -> String {
        guard !device.id.isEmpty else { return L10n.text("全部耳机") }
        if let model = model(for: device), model.compare(device.displayName, options: .caseInsensitive) != .orderedSame {
            return "\(device.displayName) · \(model)"
        }
        return device.displayName == "未知耳机" ? L10n.text("未知耳机") : device.displayName
    }
}

enum HeadphoneModel {
    private static let products: [(String, [String])] = [
        ("AirPods 1", ["A1523", "A1722", "0x2002"]),
        ("AirPods 2", ["A2032", "A2031", "0x200f"]),
        ("AirPods 3", ["A2565", "A2564", "0x2013"]),
        ("AirPods 4", ["A3053", "A3050", "A3054", "0x2019"]),
        ("AirPods 4 (ANC)", ["A3056", "A3055", "A3057", "0x201b"]),
        ("AirPods Pro 1", ["A2084", "A2083", "0x200e"]),
        ("AirPods Pro 2 (Lightning)", ["A2931", "A2699", "A2698", "0x2014"]),
        ("AirPods Pro 2 (USB-C)", ["A3047", "A3048", "A3049", "0x2024"]),
        ("AirPods Pro 3", ["A3063", "A3064", "A3065", "0x2027"]),
        ("AirPods Max (Lightning)", ["A2096", "0x200a"]),
        ("AirPods Max (USB-C)", ["A3184", "0x201f"]),
        ("AirPods Max 2", ["0x202d"]),
        ("Powerbeats 3", ["0x2003"]),
        ("Powerbeats Pro", ["0x200b"]),
        ("Powerbeats 4", ["0x200d"]),
        ("Beats Fit Pro", ["0x2012"]),
        ("Beats Solo 3", ["0x2006"]),
        ("Beats Solo Pro", ["0x200c"]),
        ("Beats Studio Buds", ["0x2011"]),
        ("Beats Studio 3", ["0x2009"]),
        ("Beats Solo 4", ["0x2025"]),
        ("Beats Solo Buds", ["0x2026"])
    ]

    static let choices = products.map(\.0)

    static func identify(_ model: String) -> String? {
        let search = model.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return products.first { _, codes in codes.contains { $0.lowercased() == search } }?.0
    }
}

struct HeadphoneIcon: View {
    let device: DeviceStats
    let model: String?
    let size: CGFloat

    var body: some View {
        Image(systemName: Fmt.symbol(for: model ?? device.displayName))
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(ListeningTheme.accent)
            .frame(width: size + 22, height: size + 22)
            .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

enum ReportSource: String, CaseIterable, Identifiable {
    case health, imported
    var id: Self { self }
    var title: String { L10n.text(self == .health ? "Apple 健康" : "已导入文件") }
}

struct SettingsView: View {
    @EnvironmentObject private var preferences: Preferences
    @Binding var source: ReportSource
    let combined: DeviceStats?
    let backup: HealthExport?
    let importing: Bool
    let importFile: (URL) -> Void
    let removeImport: () -> Void
    let importError: String?
    @State private var showImporter = false
    @State private var confirmRemove = false
    @State private var pickerError: String?

    var body: some View {
        ListeningPage {
            ListeningHeading(title: L10n.text("设置"))
            VStack(alignment: .leading, spacing: 13) {
                Text(L10n.text("数据来源")).font(.headline)
                Picker(L10n.text("数据来源"), selection: $source) {
                    Text(ReportSource.health.title).tag(ReportSource.health)
                    if backup != nil { Text(ReportSource.imported.title).tag(ReportSource.imported) }
                }
                .pickerStyle(.segmented)
                if let backup {
                    Text(L10n.format("导出日期 %@", Fmt.date(backup.date))).font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
                Button {
                    showImporter = true
                } label: {
                    Label(L10n.text("导入健康 ZIP 或 XML"), systemImage: "square.and.arrow.down")
                }
                .listeningActionStyle()
                .disabled(importing)
                if importing { ProgressView(L10n.text("正在导入…")) }
                if let error = importError ?? pickerError { Text(error).font(.caption).foregroundStyle(ListeningTheme.warning) }
                if backup != nil {
                    Button(L10n.text("移除导入记录"), role: .destructive) { confirmRemove = true }
                        .disabled(importing)
                }
                Text(L10n.text("在 iPhone 健康 App 的个人资料页导出全部健康数据。导入后可单独查看该文件，数据仅存储在本机。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            .listeningPanel()
            NavigationLink {
                LeaderboardView(combined: combined)
                    .toolbar(.visible, for: .navigationBar)
            } label: {
                HStack {
                    Label(L10n.text("排行榜"), systemImage: "trophy")
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).accessibilityHidden(true)
                }
                .listeningPanel()
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 13) {
                Text(L10n.text("外观与语言")).font(.headline)
                Picker(L10n.text("主题"), selection: $preferences.theme) {
                    ForEach(ThemeChoice.allCases) { Text($0.title).tag($0) }
                }
                Picker(L10n.text("语言"), selection: $preferences.language) {
                    Text("简体中文").tag("zh-Hans")
                    Text("English").tag("en")
                }
            }
            .listeningPanel()
            VStack(alignment: .leading, spacing: 11) {
                Toggle(L10n.text("每日时长目标"), isOn: Binding(
                    get: { preferences.dailyLimit > 0 },
                    set: { preferences.dailyLimit = $0 ? 60 : 0 }
                ))
                if preferences.dailyLimit > 0 {
                    Stepper(Fmt.hm(Double(preferences.dailyLimit) * 60), value: $preferences.dailyLimit, in: 15...1440, step: 15)
                }
            }
            .listeningPanel()
            VStack(alignment: .leading, spacing: 6) {
                Text("PodsStats").font(.headline)
                if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                    Text(L10n.format("版本 %@", version)).font(.caption).foregroundStyle(ListeningTheme.secondary)
                }
                Label(L10n.text("统计在设备上完成"), systemImage: "lock.shield")
                    .font(.subheadline)
            }
            .listeningPanel()
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.zip, .xml]) { result in
            switch result {
            case .success(let file):
                pickerError = nil
                importFile(file)
            case .failure(let error): pickerError = error.localizedDescription
            }
        }
        .confirmationDialog(L10n.text("移除导入记录？"), isPresented: $confirmRemove, titleVisibility: .visible) {
            Button(L10n.text("移除"), role: .destructive, action: removeImport)
        }
    }
}
