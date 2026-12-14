// 手动补记佩戴时长记录的本机持久化存储与统计样本转换。

import Foundation
import SwiftUI

struct ManualListeningSession: Codable, Identifiable, Equatable {
    let id: String
    var start: Date
    var durationSeconds: Double
    var deviceID: String
    var deviceName: String
    var model: String
    var avgDb: Double
    var note: String

    var end: Date { start.addingTimeInterval(max(60, durationSeconds)) }

    /// 转换为只读离线统计引擎使用的标准样本，不写入也不污染 Apple HealthKit。
    func asRawSample() -> RawSample {
        RawSample(
            start: start.timeIntervalSince1970,
            end: end.timeIntervalSince1970,
            db: max(30, min(115, avgDb)),
            name: deviceName,
            mfr: "",
            model: model,
            lid: deviceID.isEmpty ? "manual:\(deviceName)" : deviceID,
            sourceName: L10n.text("手动补记")
        )
    }
}

@MainActor
final class ManualSessionStore: ObservableObject {
    static let shared = ManualSessionStore()
    static let didChangeNotification = Notification.Name("ManualSessionStoreDidChange")

    @Published private(set) var sessions: [ManualListeningSession] = []
    private let storageKey = "listening.manualSessions.v1"

    private init() {
        sessions = Self.loadFromDefaults(key: storageKey)
    }

    nonisolated static func snapshotSamples() -> [RawSample] {
        loadFromDefaults(key: "listening.manualSessions.v1").map { $0.asRawSample() }
    }

    nonisolated private static func loadFromDefaults(key: String) -> [ManualListeningSession] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([ManualListeningSession].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.start > $1.start }
    }

    /// 新增或更新补记记录；若编码持久化失败则保留原记录不丢失。
    @discardableResult
    func upsert(_ entry: ManualListeningSession) -> Bool {
        var next = sessions
        if let idx = next.firstIndex(where: { $0.id == entry.id }) {
            next[idx] = entry
        } else {
            next.append(entry)
        }
        next.sort { $0.start > $1.start }
        return persist(next)
    }

    @discardableResult
    func remove(id: String) -> Bool {
        let next = sessions.filter { $0.id != id }
        return persist(next)
    }

    private func persist(_ next: [ManualListeningSession]) -> Bool {
        guard let encoded = try? JSONEncoder().encode(next) else { return false }
        UserDefaults.standard.set(encoded, forKey: storageKey)
        sessions = next
        NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
        return true
    }
}
