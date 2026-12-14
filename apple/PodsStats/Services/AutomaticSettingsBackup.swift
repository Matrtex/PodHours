// 前台防抖自动将非健康类偏好备份至用户选定目录或 iCloud 云盘。

import CryptoKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class AutomaticSettingsBackup: ObservableObject {
    private static let storageKey = "preferences.automaticSettingsBackup"

    private struct Destination {
        let bookmark: Data
        let name: String
        let filename: String
        var enabled: Bool
        var lastSaved: Date?
        var fingerprint: Data?

        init?(stored: [String: Any]) {
            guard let bookmark = stored["bookmark"] as? Data,
                  let name = stored["name"] as? String,
                  let identifier = stored["identifier"] as? String,
                  let id = UUID(uuidString: identifier) else { return nil }
            self.bookmark = bookmark
            self.name = name
            filename = id.uuidString
            enabled = stored["enabled"] as? Bool ?? false
            lastSaved = stored["lastSaved"] as? Date
            fingerprint = stored["fingerprint"] as? Data
        }

        init(bookmark: Data, name: String, filename: String) {
            self.bookmark = bookmark
            self.name = name
            self.filename = filename
            enabled = true
        }

        var stored: [String: Any] {
            var values: [String: Any] = ["bookmark": bookmark, "name": name,
                                         "identifier": filename, "enabled": enabled]
            values["lastSaved"] = lastSaved
            values["fingerprint"] = fingerprint
            return values
        }
    }

    private enum WriteError: Error {
        case folderAccess
        case writeFailed
    }

    @Published private var destination = UserDefaults.standard.dictionary(forKey: AutomaticSettingsBackup.storageKey)
        .flatMap(Destination.init(stored:))
    @Published private(set) var isWriting = false
    @Published private(set) var errorKey: String?
    private var attemptedFingerprint: Data?
    private var pendingUpdate = false

    var isEnabled: Bool { destination?.enabled == true }
    var folderName: String? { destination?.name }
    var lastSaved: Date? { destination?.lastSaved }

    func setEnabled(_ enabled: Bool, preferences: Preferences) {
        guard !isWriting, var destination else { return }
        destination.enabled = enabled
        save(destination)
        errorKey = nil
        attemptedFingerprint = nil
        if enabled { update(preferences: preferences, force: true) }
    }

    func chooseFolder(_ url: URL, preferences: Preferences) {
        guard !isWriting else { return }
        do {
            guard url.startAccessingSecurityScopedResource() else { throw WriteError.folderAccess }
            defer { url.stopAccessingSecurityScopedResource() }
            let bookmark = try url.bookmarkData(options: .minimalBookmark,
                                                includingResourceValuesForKeys: nil, relativeTo: nil)
            save(Destination(bookmark: bookmark, name: url.lastPathComponent,
                             filename: destination?.filename ?? UUID().uuidString))
            update(preferences: preferences, force: true)
        } catch {
            errorKey = "无法访问备份文件夹，请重新选择。"
        }
    }

    func update(preferences: Preferences, force: Bool = false, retry: Bool = false) {
        guard let destination, destination.enabled else { return }
        if isWriting {
            pendingUpdate = true
            return
        }
        guard let data = try? SettingsBackup(preferences: preferences).encoded() else {
            errorKey = "无法生成当前设置的备份。"
            return
        }
        let fingerprint = Data(SHA256.hash(data: data))
        // 只备份实际变化，忽略进度和其他默认值写入触发的通知。
        guard force || (destination.fingerprint != fingerprint &&
                       (retry || attemptedFingerprint != fingerprint)) else { return }
        attemptedFingerprint = fingerprint
        isWriting = true
        errorKey = nil
        let writer = Task.detached(priority: .utility) {
            try Self.write(data, bookmark: destination.bookmark, filename: destination.filename)
        }
        Task {
            let result = await writer.result
            switch result {
            case .success:
                var saved = destination
                saved.lastSaved = .now
                saved.fingerprint = fingerprint
                save(saved)
            case .failure(let error):
                errorKey = (error as? WriteError) == .folderAccess
                    ? "无法访问备份文件夹，请重新选择。"
                    : "自动备份失败，请检查文件夹后重试。"
            }
            isWriting = false
            if pendingUpdate {
                pendingUpdate = false
                update(preferences: preferences)
            }
        }
    }

    private func save(_ newDestination: Destination) {
        destination = newDestination
        UserDefaults.standard.set(newDestination.stored, forKey: Self.storageKey)
    }

    private nonisolated static func write(_ data: Data, bookmark: Data, filename: String) throws {
        var stale = false
        guard let folder = try? URL(resolvingBookmarkData: bookmark, options: [],
                                   relativeTo: nil, bookmarkDataIsStale: &stale),
              !stale, folder.startAccessingSecurityScopedResource() else { throw WriteError.folderAccess }
        defer { folder.stopAccessingSecurityScopedResource() }
        let url = folder.appendingPathComponent("PodHours-Settings-\(filename).json")
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var result: Result<Void, Error>?
        // 原子写入保留上一次成功的文件，协调器负责与云盘文件提供方同步。
        coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { coordinatedURL in
            result = Result { try data.write(to: coordinatedURL, options: .atomic) }
        }
        guard coordinationError == nil, let result else { throw WriteError.writeFailed }
        try result.get()
    }
}

struct AutomaticSettingsBackupSection: View {
    @EnvironmentObject private var preferences: Preferences
    @EnvironmentObject private var backup: AutomaticSettingsBackup
    @State private var choosingFolder = false
    @State private var pickerError: String?

    var body: some View {
        Section {
            Toggle(L10n.text("自动备份设置"), isOn: Binding(
                get: { backup.isEnabled },
                set: { enabled in
                    if enabled && backup.folderName == nil {
                        choosingFolder = true
                    } else {
                        backup.setEnabled(enabled, preferences: preferences)
                    }
                }
            ))
            .disabled(backup.isWriting)
            if backup.isEnabled {
                Button { choosingFolder = true } label: {
                    Label(L10n.text("更换备份文件夹"), systemImage: "folder")
                }
                .disabled(backup.isWriting)
                if let folder = backup.folderName {
                    LabeledContent(L10n.text("备份位置"), value: folder)
                }
                if let saved = backup.lastSaved {
                    LabeledContent(L10n.text("最近备份"), value: saved.formatted(date: .abbreviated, time: .shortened))
                }
                if backup.isWriting {
                    ProgressView(L10n.text("正在备份…"))
                } else {
                    Button { backup.update(preferences: preferences, force: true) } label: {
                        Label(L10n.text("立即备份"), systemImage: "arrow.clockwise.icloud")
                    }
                }
            }
            if let error = backup.errorKey {
                Text(L10n.text(error)).font(.footnote).foregroundStyle(.red)
            }
        } footer: {
            Text(L10n.text("开启后，App 在前台时会将变更的设置保存到所选文件夹。可选择 iCloud 云盘。"))
        }
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): backup.chooseFolder(url, preferences: preferences)
            case .failure(let error):
                if (error as NSError).code != NSUserCancelledError { pickerError = error.localizedDescription }
            }
        }
        .alert(pickerError ?? "", isPresented: Binding(
            get: { pickerError != nil }, set: { if !$0 { pickerError = nil } }
        )) { Button(L10n.text("关闭")) {} }
    }
}
