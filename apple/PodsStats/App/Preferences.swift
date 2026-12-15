// 用户偏好持久化存储（主题、语言、高刷帧率、目标与更新设置）。

import SwiftUI
import UIKit
import WidgetKit

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, scheduled, light, dark
    var id: Self { self }

    var title: String {
        switch self {
        case .system: return L10n.text("跟随系统")
        case .scheduled: return L10n.text("按时间")
        case .light: return L10n.text("浅色")
        case .dark: return L10n.text("深色")
        }
    }

    var resolvedScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        case .scheduled:
            let hour = Calendar.current.component(.hour, from: Date())
            return (hour >= 7 && hour < 19) ? .light : .dark
        }
    }
}

enum UIStyleMode: String, CaseIterable, Identifiable {
    case standard, classic, aurora
    var id: Self { self }

    var title: String {
        switch self {
        case .standard: return L10n.text("默认")
        case .classic: return L10n.text("经典款")
        case .aurora: return L10n.text("极光款")
        }
    }
}

enum HomeMotionStyle: String, CaseIterable, Identifiable {
    case musicWave, starRing, minimal
    var id: Self { self }

    var title: String {
        switch self {
        case .musicWave: return L10n.text("音乐动效")
        case .starRing: return L10n.text("星环粒子")
        case .minimal: return L10n.text("极简静态")
        }
    }
}

enum WidgetStyleChoice: String, CaseIterable, Identifiable {
    case followApp, frostedLight, frostedDark, transparent, christmas
    var id: Self { self }

    var title: String {
        switch self {
        case .followApp: return L10n.text("跟随 App")
        case .frostedLight: return L10n.text("系统磨砂白")
        case .frostedDark: return L10n.text("系统磨砂黑")
        case .transparent: return L10n.text("全透明")
        case .christmas: return L10n.text("圣诞夜")
        }
    }
}

enum BatteryDisplayStyle: String, CaseIterable, Identifiable {
    case horizontal, vertical
    var id: Self { self }

    var title: String {
        switch self {
        case .horizontal: return L10n.text("横向电池")
        case .vertical: return L10n.text("纵向电量")
        }
    }
}

struct CustomDisplayDevice: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var model: String
    var color: String
}

@MainActor
final class Preferences: ObservableObject {
    @Published var language = L10n.storedLanguage {
        didSet { UserDefaults.standard.set(language, forKey: L10n.languageKey) }
    }

    /// 实际生效的具体语言代码（当选择「跟随系统」时解析为当前系统首选语种）。
    var resolvedLanguage: String {
        L10n.resolvedLanguage(language)
    }
    @Published var theme = ThemeChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.theme") ?? "") ?? .system {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: "preferences.theme")
            ListeningSnapshot.saveAppTheme(theme.resolvedEffective.rawValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var autoHolidayTheme: Bool = (UserDefaults.standard.object(forKey: ThemeChoice.autoHolidayKey) as? Bool) ?? true {
        didSet {
            UserDefaults.standard.set(autoHolidayTheme, forKey: ThemeChoice.autoHolidayKey)
            ListeningSnapshot.saveAppTheme(theme.resolvedEffective.rawValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var appearanceMode = AppearanceMode(rawValue: UserDefaults.standard.string(forKey: "preferences.appearanceMode") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: "preferences.appearanceMode") }
    }
    @Published var uiStyle = UIStyleMode(rawValue: UserDefaults.standard.string(forKey: "preferences.uiStyle") ?? "") ?? .standard {
        didSet { UserDefaults.standard.set(uiStyle.rawValue, forKey: "preferences.uiStyle") }
    }
    @Published var homeMotion = HomeMotionStyle(rawValue: UserDefaults.standard.string(forKey: "preferences.homeMotion") ?? "") ?? .musicWave {
        didSet { UserDefaults.standard.set(homeMotion.rawValue, forKey: "preferences.homeMotion") }
    }
    @Published var widgetStyle = WidgetStyleChoice(rawValue: UserDefaults.standard.string(forKey: "preferences.widgetStyle") ?? "") ?? .followApp {
        didSet {
            UserDefaults.standard.set(widgetStyle.rawValue, forKey: "preferences.widgetStyle")
            ListeningSnapshot.saveWidgetStyle(widgetStyle.rawValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var batteryStyle = BatteryDisplayStyle(rawValue: UserDefaults.standard.string(forKey: "preferences.batteryStyle") ?? "") ?? .horizontal {
        didSet { UserDefaults.standard.set(batteryStyle.rawValue, forKey: "preferences.batteryStyle") }
    }
    @Published var minimalEffects = UserDefaults.standard.bool(forKey: "preferences.minimalEffects") {
        didSet {
            UserDefaults.standard.set(minimalEffects, forKey: "preferences.minimalEffects")
            DiagnosticsLogger.shared.record(.perf, category: "Effects", "切换省电/关闭花里胡哨：\(minimalEffects ? "开启" : "关闭")")
        }
    }
    @Published var usesMatrixClock: Bool = (UserDefaults.standard.object(forKey: "preferences.usesMatrixClock") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(usesMatrixClock, forKey: "preferences.usesMatrixClock") }
    }
    @Published var highRefreshRateEnabled: Bool = (UserDefaults.standard.object(forKey: "preferences.highRefreshRateEnabled") as? Bool) ?? true {
        didSet {
            UserDefaults.standard.set(highRefreshRateEnabled, forKey: "preferences.highRefreshRateEnabled")
            DisplayFrameRateController.shared.apply(enabled: highRefreshRateEnabled, selection: preferredRefreshRate)
        }
    }
    @Published var preferredRefreshRate: DisplayFrameRate = DisplayFrameRate(
        rawValue: UserDefaults.standard.integer(forKey: "preferences.preferredRefreshRate")
    ) ?? .auto {
        didSet {
            UserDefaults.standard.set(preferredRefreshRate.rawValue, forKey: "preferences.preferredRefreshRate")
            DisplayFrameRateController.shared.apply(enabled: highRefreshRateEnabled, selection: preferredRefreshRate)
        }
    }
    @Published var autoCheckUpdates: Bool = ReleaseHistoryDefaults.isAutoCheckUpdatesEnabled {
        didSet { UserDefaults.standard.set(autoCheckUpdates, forKey: ReleaseHistoryDefaults.autoCheckUpdatesKey) }
    }
    @Published var dailyLimit = UserDefaults.standard.integer(forKey: "preferences.dailyLimit") {
        didSet { UserDefaults.standard.set(dailyLimit, forKey: "preferences.dailyLimit") }
    }
    /// 卡片玻璃透明度（0.0 = 实心质感，1.0 = 通透玻璃，默认 0.35）。
    @Published var cardTransparency: Double = (UserDefaults.standard.object(forKey: "preferences.cardTransparency") as? Double) ?? 0.35 {
        didSet { UserDefaults.standard.set(cardTransparency, forKey: "preferences.cardTransparency") }
    }
    /// 卡片主题染色强度（0.0 = 极淡中性，1.0 = 浓郁透染，默认 0.45）。
    @Published var cardTintStrength: Double = (UserDefaults.standard.object(forKey: "preferences.cardTintStrength") as? Double) ?? 0.45 {
        didSet { UserDefaults.standard.set(cardTintStrength, forKey: "preferences.cardTintStrength") }
    }
    /// 「极光流彩」背景已启用的页面集合（逗号分隔：today,report,devices）。
    @Published var auroraFlowPages: String = UserDefaults.standard.string(forKey: "preferences.auroraFlowPages") ?? "" {
        didSet { UserDefaults.standard.set(auroraFlowPages, forKey: "preferences.auroraFlowPages") }
    }
    /// 统计页是否显示降噪与环境音量评估卡片。
    @Published var showNoiseReductionCard: Bool = (UserDefaults.standard.object(forKey: "preferences.showNoiseReductionCard") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(showNoiseReductionCard, forKey: "preferences.showNoiseReductionCard") }
    }
    /// 概览页「正在佩戴」卡片在未检测到外接耳机时是否自动隐藏。
    @Published var autoHideLiveWearing: Bool = (UserDefaults.standard.object(forKey: "preferences.autoHideLiveWearing") as? Bool) ?? false {
        didSet { UserDefaults.standard.set(autoHideLiveWearing, forKey: "preferences.autoHideLiveWearing") }
    }
    @Published private(set) var customDevices: [CustomDisplayDevice] = {
        guard let data = UserDefaults.standard.data(forKey: "preferences.customDisplayDevices"),
              let list = try? JSONDecoder().decode([CustomDisplayDevice].self, from: data) else { return [] }
        return list
    }()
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

    func addCustomDisplayDevice(name: String, model: String, color: DeviceColor) {
        let cleaned = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        guard !cleaned.isEmpty else { return }
        let entry = CustomDisplayDevice(id: "custom-display-\(UUID().uuidString)", name: cleaned, model: model, color: color.rawValue)
        customDevices.append(entry)
        saveCustomDevices()
        DiagnosticsLogger.shared.record(.info, category: "Devices", "添加外观展示设备：\(cleaned)")
    }

    func removeCustomDisplayDevice(id: String) {
        customDevices.removeAll { $0.id == id }
        saveCustomDevices()
    }

    private func saveCustomDevices() {
        if let data = try? JSONEncoder().encode(customDevices) {
            UserDefaults.standard.set(data, forKey: "preferences.customDisplayDevices")
        }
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
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @AppStorage(HeadphonePhotoStore.revisionKey) private var photoRevision = ""
    @State private var localPhoto: UIImage?
    @State private var loadedDevice: String?
    @State private var loadedCatalogImage: CGImage?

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
        let isRegular = horizontalSize == .regular
        let glyphSize = isRegular ? size * 1.12 : size
        let boxPadding: CGFloat = isRegular ? 28 : 22
        let boxCorner: CGFloat = isRegular ? 14 : 12
        let tint = appearance.color(for: "\(device.displayName) \(model ?? device.model)")
        let icon = model.map(Fmt.symbol) ?? "headphones"
        let photo = showsLocalPhoto && loadedDevice == device.id
            ? (localPhoto ?? HeadphonePhotoStore.cachedImage(for: device.id, revision: photoRevision))
            : nil
        let targetPixels = Int(max(112, (glyphSize + boxPadding) * 3))
        let catalogProduct = photo == nil ? model.flatMap(HeadphoneCatalog.product(for:)) : nil
        let catalogPhoto = catalogProduct?.photo
        let catalogImage = photo == nil ? (loadedCatalogImage ?? catalogPhoto?.cachedImage(maxPixelSize: targetPixels)) : nil
        let usesAudioMark = photo == nil && catalogImage == nil && fallbackToAudioMark && catalogPhoto == nil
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
                    .font(.system(size: glyphSize, weight: .medium))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: glyphSize + boxPadding, height: glyphSize + boxPadding)
        .background(usesAudioMark ? Color.clear : photoBackground, in: RoundedRectangle(cornerRadius: boxCorner))
        .clipShape(RoundedRectangle(cornerRadius: boxCorner))
        .accessibilityHidden(true)
        .task(id: "\(device.id)|\(photoRevision)|\(catalogPhoto?.file ?? "")") {
            if showsLocalPhoto, !device.id.isEmpty {
                let image = await HeadphonePhotoStore.loadImage(device.id, revision: photoRevision)
                if Task.isCancelled { return }
                localPhoto = image
                loadedDevice = device.id
                if image != nil { return }
            }
            if let catalogPhoto {
                let decoded = await catalogPhoto.loadImageAsync(maxPixelSize: targetPixels)
                if !Task.isCancelled { loadedCatalogImage = decoded }
            } else {
                loadedCatalogImage = nil
            }
        }
    }
}

enum ReportSource: String, CaseIterable, Identifiable {
    case health, imported
    var id: Self { self }
    var title: String { L10n.text(self == .health ? "Apple 健康" : "已导入文件") }
}
