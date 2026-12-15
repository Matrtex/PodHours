// 非健康偏好设置 JSON 导入导出与校验服务。

import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct SettingsBackup: Codable {
    struct DeviceSettings: Codable {
        let models: [String: String]
        let names: [String: String]
        let colors: [String: String]
        let collections: [String: String]
        let groups: [String: String]
        let hidden: [String]

        var count: Int { identifiers.count }

        private var identifiers: Set<String> {
            Set(models.keys)
                .union(names.keys)
                .union(colors.keys)
                .union(collections.keys)
                .union(groups.keys)
                .union(groups.values)
                .union(hidden)
        }

        func validate() throws {
            // 设备设置使用型号等元数据生成的稳定键。限制条目长度和数量，拒绝无效分组。
            let keys = identifiers
            guard keys.count <= 1_000,
                  keys.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 1_024 }),
                  models.values.allSatisfy({ !$0.isEmpty && $0.count <= 128 }),
                  names.values.allSatisfy({ !$0.isEmpty && $0.count <= 64 }),
                  colors.values.allSatisfy({ DeviceColor(rawValue: $0) != nil }),
                  collections.values.allSatisfy({ !$0.isEmpty && $0.count <= 40 }),
                  groups.values.allSatisfy({ groups[$0] == nil }),
                  Set(hidden).count == hidden.count else {
                throw BackupError.invalid
            }
        }
    }

    private struct Header: Decodable {
        let format: String
        let version: Int
    }

    private static let formatIdentifier = "dev.daipai.podhours.settings"
    private static let currentVersion = 1
    private static let maximumBytes = 1_048_576

    let format: String
    let version: Int
    let language: String
    let theme: String
    let dailyLimit: Int
    let countedGap: Int
    let healthHistoryDays: Int
    let dailyOrder: String
    let dailyHidden: String
    let timelineStyle: String
    let deviceSort: String
    let winterScene: Bool
    let winterTilt: Bool?
    let winterSnowfall: Bool?
    let winterFrost: Bool?
    let winterSnowCap: Bool?
    let autoHolidayTheme: Bool?
    let cardTransparency: Double?
    let cardTintStrength: Double?
    let devices: DeviceSettings

    @MainActor
    init(preferences: Preferences) {
        let defaults = UserDefaults.standard
        format = Self.formatIdentifier
        version = Self.currentVersion
        language = preferences.language
        theme = preferences.theme.rawValue
        dailyLimit = preferences.dailyLimit
        countedGap = defaults.object(forKey: "preferences.countedGap") as? Int ?? 60
        healthHistoryDays = defaults.integer(forKey: "preferences.healthHistoryDays")
        dailyOrder = defaults.string(forKey: "preferences.dailyOrder") ?? ""
        dailyHidden = defaults.string(forKey: "preferences.dailyHidden") ?? ""
        timelineStyle = defaults.string(forKey: "preferences.timelineStyle") ?? "bars"
        deviceSort = defaults.string(forKey: "preferences.deviceSort") ?? "duration"
        let legacyScene = defaults.object(forKey: WinterPreferences.legacySceneKey) as? Bool
            ?? WinterPreferences.defaultEnabled
        // 迁移后显式关闭的特效优先于旧版或默认值。
        winterScene = defaults.object(forKey: WinterPreferences.snowfallKey) as? Bool ?? legacyScene
        winterTilt = defaults.object(forKey: WinterPreferences.tiltKey) as? Bool ?? true
        winterSnowfall = winterScene
        winterFrost = defaults.object(forKey: WinterPreferences.frostKey) as? Bool ?? legacyScene
        winterSnowCap = defaults.object(forKey: WinterPreferences.snowCapKey) as? Bool ?? legacyScene
        autoHolidayTheme = defaults.object(forKey: ThemeChoice.autoHolidayKey) as? Bool ?? true
        cardTransparency = defaults.object(forKey: "preferences.cardTransparency") as? Double ?? preferences.cardTransparency
        cardTintStrength = defaults.object(forKey: "preferences.cardTintStrength") as? Double ?? preferences.cardTintStrength
        devices = preferences.exportDeviceSettings()
    }

    private func validate() throws {
        let dailySections = Set(DailySection.allCases.map(\.rawValue))
        guard L10n.isValidStoredLanguage(language),
              ThemeChoice(rawValue: theme) != nil,
              (0...1_440).contains(dailyLimit),
              [0, 30, 60, 120, 180, 300].contains(countedGap),
              [0, 1, 7, 30].contains(healthHistoryDays),
              Self.isSectionList(dailyOrder, allowed: dailySections),
              Self.isSectionList(dailyHidden, allowed: dailySections),
              ["ring", "bars", "list"].contains(timelineStyle),
              ["duration", "recent", "name"].contains(deviceSort),
              cardTransparency.map({ (0...1).contains($0) }) ?? true,
              cardTintStrength.map({ (0...1).contains($0) }) ?? true else {
            throw BackupError.invalid
        }
        try devices.validate()
    }

    private static func isSectionList(_ list: String, allowed: Set<String>) -> Bool {
        let entries = list.split(separator: ",").map(String.init)
        let unique = Set(entries)
        return unique.count == entries.count && unique.isSubset(of: allowed)
    }

    @MainActor
    func restore(to preferences: Preferences) throws {
        try validate()
        guard let restoredTheme = ThemeChoice(rawValue: theme) else { throw BackupError.invalid }
        let defaults = UserDefaults.standard
        defaults.set(dailyOrder, forKey: "preferences.dailyOrder")
        defaults.set(dailyHidden, forKey: "preferences.dailyHidden")
        defaults.set(timelineStyle, forKey: "preferences.timelineStyle")
        defaults.set(deviceSort, forKey: "preferences.deviceSort")
        defaults.set(winterScene, forKey: WinterPreferences.legacySceneKey)
        defaults.set(winterSnowfall ?? winterScene, forKey: WinterPreferences.snowfallKey)
        defaults.set(winterFrost ?? winterScene, forKey: WinterPreferences.frostKey)
        defaults.set(winterSnowCap ?? winterScene, forKey: WinterPreferences.snowCapKey)
        if let winterTilt { defaults.set(winterTilt, forKey: WinterPreferences.tiltKey) }
        if let autoHolidayTheme { preferences.autoHolidayTheme = autoHolidayTheme }
        if let cardTransparency { preferences.cardTransparency = cardTransparency }
        if let cardTintStrength { preferences.cardTintStrength = cardTintStrength }
        defaults.set(countedGap, forKey: "preferences.countedGap")
        defaults.set(healthHistoryDays, forKey: "preferences.healthHistoryDays")
        preferences.restoreDeviceSettings(devices)
        preferences.dailyLimit = dailyLimit
        preferences.language = language
        preferences.theme = restoredTheme
    }

    func encoded() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        guard data.count <= Self.maximumBytes else { throw BackupError.tooLarge }
        return data
    }

    static func read(from url: URL) throws -> Self {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var result: Result<Self, Error>?
        // 文件协调由后台任务执行，可以等待系统将所选 iCloud 文件下载到本机。
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            result = Result { try decode(readData(from: coordinatedURL)) }
        }
        guard coordinationError == nil, let result else { throw BackupError.unreadable }
        return try result.get()
    }

    private static func readData(from url: URL) throws -> Data {
        guard let kind = try? url.resourceValues(forKeys: [.isRegularFileKey]), kind.isRegularFile == true,
              let file = try? FileHandle(forReadingFrom: url) else { throw BackupError.unreadable }
        defer { try? file.close() }
        var data = Data()
        while data.count <= maximumBytes {
            try Task.checkCancellation()
            let chunk: Data?
            do {
                chunk = try file.read(upToCount: min(65_536, maximumBytes + 1 - data.count))
            } catch {
                throw BackupError.unreadable
            }
            guard let chunk, !chunk.isEmpty else { return data }
            data.append(chunk)
        }
        throw BackupError.tooLarge
    }

    private static func decode(_ data: Data) throws -> Self {
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data), header.format == formatIdentifier else {
            throw BackupError.invalid
        }
        guard header.version == currentVersion else { throw BackupError.unsupported }
        guard let backup = try? decoder.decode(Self.self, from: data) else { throw BackupError.invalid }
        try backup.validate()
        return backup
    }
}

private enum BackupError: LocalizedError {
    case unreadable, invalid, unsupported, tooLarge

    var errorDescription: String? {
        switch self {
        case .unreadable: return L10n.text("无法读取所选的备份文件。")
        case .invalid: return L10n.text("所选文件不是有效的 PodHours 设置备份。")
        case .unsupported: return L10n.text("此设置备份版本不受支持。")
        case .tooLarge: return L10n.text("设置备份超过 1 MB。")
        }
    }
}

private struct SettingsBackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw BackupError.unreadable }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsBackupView: View {
    @EnvironmentObject private var preferences: Preferences
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var document: SettingsBackupDocument?
    @State private var importURL: URL?
    @State private var pending: SettingsBackup?
    @State private var feedback: String?
    @State private var error: String?

    var body: some View {
        Form {
            AutomaticSettingsBackupSection()
            Section {
                Button(action: prepareExport) {
                    Label(L10n.text("导出设置备份"), systemImage: "square.and.arrow.up")
                }
                .fileExporter(isPresented: $showingExporter, document: document, contentType: .json,
                              defaultFilename: "PodHours-Settings-\(backupDay)") { result in
                    document = nil
                    switch result {
                    case .success: feedback = L10n.text("设置备份已导出。")
                    case .failure(let exportError): showError(exportError)
                    }
                }
                Button { showingImporter = true } label: {
                    Label(L10n.text("导入设置备份"), systemImage: "square.and.arrow.down")
                }
                .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                    feedback = nil
                    switch result {
                    case .success(let url): importURL = url
                    case .failure(let importError): showError(importError)
                    }
                }
                if importURL != nil { ProgressView(L10n.text("正在导入…")) }
                if let feedback {
                    Text(feedback).font(.footnote).foregroundStyle(ListeningTheme.secondary)
                }
            } footer: {
                Text(L10n.text("在系统文件选择器中选取 iCloud 云盘保存备份。另一台设备可从同一位置导入。"))
            }
            Section {
                Text(L10n.text("备份包含应用偏好和设备设置。健康记录、照片、心情记录和排行榜凭据保留在原设备。"))
                    .font(.footnote)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .disabled(importURL != nil)
        .navigationTitle(L10n.text("设置备份"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background {
            ListeningTheme.background.ignoresSafeArea()
            AmbientGlassBackdrop().ignoresSafeArea()
        }
        .listeningBarBackground(for: .navigationBar)
        .task(id: importURL) {
            if let url = importURL { await prepareRestore(url) }
        }
        .confirmationDialog(L10n.text("恢复设置备份？"), isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } }
        ), titleVisibility: .visible, presenting: pending) { backup in
            Button(L10n.text("恢复设置"), role: .destructive) { restore(backup) }
            Button(L10n.text("取消"), role: .cancel) {}
        } message: { backup in
            Text(L10n.format("恢复后将替换本机的对应设置。备份包含 %lld 条设备设置。", Int64(backup.devices.count)))
        }
        .alert(error ?? "", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button(L10n.text("关闭")) {} }
    }

    private var backupDay: String {
        Date().formatted(.iso8601.year().month().day().dateSeparator(.dash))
    }

    @MainActor
    private func prepareExport() {
        feedback = nil
        do {
            document = SettingsBackupDocument(data: try SettingsBackup(preferences: preferences).encoded())
            showingExporter = true
        } catch {
            showError(error)
        }
    }

    @MainActor
    private func prepareRestore(_ url: URL) async {
        let reader = Task.detached(priority: .userInitiated) { try SettingsBackup.read(from: url) }
        let result = await withTaskCancellationHandler {
            await reader.result
        } onCancel: {
            reader.cancel()
        }
        guard !Task.isCancelled else { return }
        importURL = nil
        switch result {
        case .success(let backup): pending = backup
        case .failure(let readError): showError(readError)
        }
    }

    @MainActor
    private func restore(_ backup: SettingsBackup) {
        do {
            try backup.restore(to: preferences)
            feedback = L10n.text("设置备份已恢复。")
        } catch {
            showError(error)
        }
    }

    private func showError(_ value: Error) {
        guard (value as NSError).code != NSUserCancelledError else { return }
        error = value.localizedDescription
    }
}
