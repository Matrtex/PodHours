import SwiftUI
import UniformTypeIdentifiers
import UIKit

enum ThemeChoice: String, CaseIterable, Identifiable {
    case indigo, system, light, dark, lavender, aurora
    var id: Self { self }

    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .lavender: return .light
        case .indigo, .dark, .aurora: return .dark
        }
    }

    var title: String {
        switch self {
        case .indigo: return L10n.text("靛蓝")
        case .system: return L10n.text("跟随系统")
        case .light: return L10n.text("浅色")
        case .dark: return L10n.text("深色")
        case .lavender: return L10n.text("暮紫")
        case .aurora: return L10n.text("极光")
        }
    }
}

@MainActor
final class Preferences: ObservableObject {
    @Published var language = L10n.language {
        didSet { UserDefaults.standard.set(language, forKey: L10n.languageKey) }
    }
    @Published var theme = ThemeChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.theme") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "preferences.theme") }
    }
    @Published var dailyLimit = UserDefaults.standard.integer(forKey: "preferences.dailyLimit") {
        didSet { UserDefaults.standard.set(dailyLimit, forKey: "preferences.dailyLimit") }
    }
    @Published private var models = UserDefaults.standard.dictionary(forKey: "preferences.models") as? [String: String] ?? [:]
    @Published private var names = UserDefaults.standard.dictionary(forKey: "preferences.deviceNames") as? [String: String] ?? [:]
    @Published private var colors = UserDefaults.standard.dictionary(forKey: "preferences.deviceColors") as? [String: String] ?? [:]
    @Published private var collections = UserDefaults.standard.dictionary(forKey: "preferences.deviceCollections") as? [String: String] ?? [:]
    @Published private(set) var groups = UserDefaults.standard.dictionary(forKey: "preferences.deviceGroups") as? [String: String] ?? [:]
    @Published private(set) var hidden = Set(UserDefaults.standard.stringArray(forKey: "preferences.hiddenDevices") ?? [])

    func exportDeviceSettings() -> SettingsBackup.DeviceSettings {
        SettingsBackup.DeviceSettings(models: models, names: names, colors: colors,
                                      collections: collections, groups: groups, hidden: hidden.sorted())
    }

    func restoreDeviceSettings(_ settings: SettingsBackup.DeviceSettings) {
        models = settings.models
        names = settings.names
        colors = settings.colors
        collections = settings.collections
        groups = settings.groups
        hidden = Set(settings.hidden)
        let defaults = UserDefaults.standard
        defaults.set(models, forKey: "preferences.models")
        defaults.set(names, forKey: "preferences.deviceNames")
        defaults.set(colors, forKey: "preferences.deviceColors")
        defaults.set(collections, forKey: "preferences.deviceCollections")
        defaults.set(groups, forKey: "preferences.deviceGroups")
        defaults.set(settings.hidden, forKey: "preferences.hiddenDevices")
    }

    func rename(_ name: String, device: DeviceStats) {
        let cleaned = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(64))
        names[device.id] = cleaned.isEmpty ? nil : cleaned
        UserDefaults.standard.set(names, forKey: "preferences.deviceNames")
    }

    func appearance(_ device: DeviceStats) -> DeviceColor {
        DeviceColor(rawValue: colors[device.id] ?? "") ?? .automatic
    }

    func collection(_ device: DeviceStats) -> String {
        collections[device.id, default: ""]
    }

    func setCollection(_ name: String, device: DeviceStats) {
        let cleaned = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        collections[device.id] = cleaned.isEmpty ? nil : cleaned
        UserDefaults.standard.set(collections, forKey: "preferences.deviceCollections")
    }

    func setAppearance(_ appearance: DeviceColor, device: DeviceStats) {
        colors[device.id] = appearance == .automatic ? nil : appearance.rawValue
        UserDefaults.standard.set(colors, forKey: "preferences.deviceColors")
    }

    func setHidden(_ isHidden: Bool, device: DeviceStats) {
        if isHidden { hidden.insert(device.id) } else { hidden.remove(device.id) }
        UserDefaults.standard.set(Array(hidden), forKey: "preferences.hiddenDevices")
    }

    func merge(_ device: DeviceStats, into destination: DeviceStats) {
        for member in groups.keys.filter({ groups[$0] == device.id }) { groups[member] = destination.id }
        groups[device.id] = destination.id
        UserDefaults.standard.set(groups, forKey: "preferences.deviceGroups")
    }

    func separate(_ device: DeviceStats) {
        groups[device.id] = nil
        UserDefaults.standard.set(groups, forKey: "preferences.deviceGroups")
    }

    func model(for device: DeviceStats) -> String? {
        if let override = modelOverride(for: device) {
            return override == HeadphoneCatalog.unknownModel ? nil : override
        }
        return HeadphoneCatalog.identify(device.model) ?? HeadphoneCatalog.identify(device.displayName)
    }

    func modelOverride(for device: DeviceStats) -> String? {
        models[device.id]
    }

    func setModel(_ name: String, for device: DeviceStats) {
        models[device.id] = name.isEmpty ? nil : name
        UserDefaults.standard.set(models, forKey: "preferences.models")
    }

    func name(for device: DeviceStats) -> String {
        guard !device.id.isEmpty else { return L10n.text("全部耳机") }
        if let name = names[device.id] { return name }
        if let model = model(for: device), model.compare(device.displayName, options: .caseInsensitive) != .orderedSame {
            return "\(device.displayName) · \(model)"
        }
        return device.displayName == "未知耳机" ? L10n.text("未知耳机") : device.displayName
    }
}

enum DeviceColor: String, CaseIterable, Identifiable {
    case automatic, graphite, blue, mint, rose, silver

    var id: Self { self }

    var title: String {
        switch self {
        case .automatic: return L10n.text("自动识别")
        case .graphite: return L10n.text("石墨黑")
        case .blue: return L10n.text("海蓝")
        case .mint: return L10n.text("薄荷绿")
        case .rose: return L10n.text("玫瑰粉")
        case .silver: return L10n.text("银色")
        }
    }

    func color(for name: String) -> Color {
        switch self {
        case .automatic:
            let keywords: [(DeviceColor, [String])] = [
                (.graphite, ["黑", "black", "midnight", "graphite"]),
                (.blue, ["蓝", "blue"]), (.mint, ["绿", "green", "mint"]),
                (.rose, ["粉", "pink", "rose"]), (.silver, ["银", "白", "white", "silver"])
            ]
            return keywords.first { $0.1.contains { name.localizedCaseInsensitiveContains($0) } }?.0.color(for: "")
                ?? ListeningTheme.accent
        case .graphite: return .primary
        case .blue: return .blue
        case .mint: return .teal
        case .rose: return .pink
        case .silver: return .gray
        }
    }
}

struct HeadphoneIcon: View {
    let device: DeviceStats
    let model: String?
    let size: CGFloat
    var appearance: DeviceColor = .automatic
    var showsLocalPhoto = true
    var fallbackToAudioMark = false
    @AppStorage(HeadphonePhotoStore.revisionKey) private var photoRevision = ""
    @State private var localPhoto: UIImage?
    @State private var loadedDevice: String?

    init(device: DeviceStats, model: String?, size: CGFloat, appearance: DeviceColor = .automatic,
         showsLocalPhoto: Bool = true, fallbackToAudioMark: Bool = false) {
        self.device = device
        self.model = model
        self.size = size
        self.appearance = appearance
        self.showsLocalPhoto = showsLocalPhoto
        self.fallbackToAudioMark = fallbackToAudioMark
    }

    var body: some View {
        let tint = appearance.color(for: "\(device.displayName) \(model ?? device.model)")
        let icon = model.map(Fmt.symbol) ?? "headphones"
        let photo = showsLocalPhoto && loadedDevice == device.id ? localPhoto : nil
        let usesAudioMark = photo == nil && fallbackToAudioMark
        Group {
            if let photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else if usesAudioMark {
                ReportAudioMark()
            } else {
                Image(systemName: UIImage(systemName: icon) == nil ? "headphones" : icon)
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size + 22, height: size + 22)
        .background(usesAudioMark ? Color.clear : tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
        .task(id: "\(device.id)|\(photoRevision)") {
            guard showsLocalPhoto, !device.id.isEmpty else { return }
            let bytes = await HeadphonePhotoStore.load(device.id)
            guard !Task.isCancelled else { return }
            localPhoto = bytes.flatMap { UIImage(data: $0) }
            loadedDevice = device.id
        }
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
    let devices: [DeviceStats]
    let backup: HealthExport?
    let importing: Bool
    let importFile: (URL) -> Void
    let removeImport: () -> Void
    let importError: String?
    @State private var showImporter = false
    @State private var confirmRemove = false
    @State private var pickerError: String?
    @AppStorage("preferences.countedGap") private var countedGap = 60
    @AppStorage("preferences.healthHistoryDays") private var healthHistoryDays = 0

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("个人"))
            ProfileEditor()
            if let combined {
                PersonalRecords(stats: combined)
                navigationEntry("年度报告", symbol: "calendar.badge.clock") {
                    AnnualReportView(combined: combined, devices: devices)
                }
            }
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
                if source == .health {
                    Picker(L10n.text("健康记录读取范围"), selection: $healthHistoryDays) {
                        Text(L10n.text("全部")).tag(0)
                        Text(L10n.text("今天")).tag(1)
                        Text(L10n.text("近 7 天")).tag(7)
                        Text(L10n.text("近 30 天")).tag(30)
                    }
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
            navigationEntry("排行榜", symbol: "trophy") {
                LeaderboardView(combined: combined)
            }
            navigationEntry("聆听提醒", symbol: "bell") { ListeningReminderView() }
            navigationEntry("设置备份", symbol: "icloud") { SettingsBackupView() }
            navigationEntry("小组件预览", symbol: "rectangle.grid.1x2") { WidgetPreviewView() }
            navigationEntry("整理今日概览", symbol: "rectangle.3.group") { DailyLayoutView() }
            VStack(alignment: .leading, spacing: 13) {
                Text(L10n.text("外观与语言")).font(.headline)
                Picker(L10n.text("主题"), selection: $preferences.theme) {
                    ForEach(ThemeChoice.allCases) { Text($0.title).tag($0) }
                }
                Picker(L10n.text("语言"), selection: $preferences.language) {
                    ForEach(L10n.languages, id: \.code) { language in
                        Text(language.label).tag(language.code)
                    }
                }
            }
            .listeningPanel()
            navigationEntry("背景与图标", symbol: "photo.on.rectangle") { AppearanceOptions() }
            VStack(alignment: .leading, spacing: 11) {
                Picker(L10n.text("计入聆听空档"), selection: $countedGap) {
                    Text(L10n.text("关闭")).tag(0)
                    ForEach([30, 60, 120, 180], id: \.self) { seconds in
                        Text(L10n.format("%lld 秒", Int64(seconds))).tag(seconds)
                    }
                }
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
                NavigationLink {
                    FeedbackView().toolbar(.visible, for: .navigationBar)
                } label: {
                    Label(L10n.text("意见反馈"), systemImage: "bubble.left")
                }
                NavigationLink {
                    AppReleaseHistoryView().toolbar(.visible, for: .navigationBar)
                } label: {
                    Label(L10n.text("版本记录"), systemImage: "clock.arrow.circlepath")
                }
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

    private func navigationEntry<Destination: View>(_ title: String, symbol: String,
                                                    @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination().toolbar(.visible, for: .navigationBar)
        } label: {
            HStack {
                Label(L10n.text(title), systemImage: symbol)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).accessibilityHidden(true)
            }
            .listeningPanel()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
