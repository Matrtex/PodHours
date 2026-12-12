import SwiftUI
import UIKit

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
    @Published private(set) var models = UserDefaults.standard.dictionary(forKey: "preferences.models") as? [String: String] ?? [:]
    @Published private(set) var names = UserDefaults.standard.dictionary(forKey: "preferences.deviceNames") as? [String: String] ?? [:]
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
        let catalogImage = photo == nil
            ? model.flatMap(HeadphoneCatalog.product(for:))?.photo?.image(maxPixelSize: 192)
            : nil
        let usesAudioMark = photo == nil && catalogImage == nil && fallbackToAudioMark
        let photoBackground = catalogImage != nil ? tint.opacity(0.08) : tint.opacity(0.12)
        Group {
            if let photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
            } else if let catalogImage {
                Image(decorative: catalogImage, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .padding(4)
            } else if usesAudioMark {
                ReportAudioMark()
            } else {
                Image(systemName: UIImage(systemName: icon) == nil ? "headphones" : icon)
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size + 22, height: size + 22)
        .background(usesAudioMark ? Color.clear : photoBackground, in: RoundedRectangle(cornerRadius: 12))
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
