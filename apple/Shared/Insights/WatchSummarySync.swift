// iPhone 与 Apple Watch 之间 WatchConnectivity 摘要同步器。

import Combine
import Foundation
import WatchConnectivity
import WidgetKit

final class WatchSummarySync: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchSummarySync()
    private static let snapshotKey = "listeningSnapshot"
    private static let revisionKey = "listeningSnapshotRevision"
    private static let requestKey = "requestListeningSnapshot"
    #if os(watchOS)
    private static let phoneSnapshotFilename = "PhoneSummarySnapshot.json"
    @Published private(set) var summary: ListeningSnapshot? = WatchSummarySync.loadInitialPhoneSummary()
    var localSnapshotProvider: (@MainActor () -> ListeningSnapshot?)?
    #else
    @Published private(set) var summary = ListeningSnapshot.load()
    #endif

    #if os(iOS)
    private var hasPublished = false
    #elseif os(watchOS)
    enum RequestStatus { case idle, syncing, synced, unavailable, failed }

    private static let lastRevisionKey = "watch.listeningSnapshotRevision"
    @Published private(set) var requestStatus = RequestStatus.idle
    private var requestingAfterActivation = false

    private static func loadInitialPhoneSummary() -> ListeningSnapshot? {
        if let saved = ListeningSnapshot.load(filename: phoneSnapshotFilename) {
            return saved
        }
        // 向下兼容旧版文件，但仅迁移非手表本地生成的摘要，防止旧手表缓存冒充手机摘要。
        if let legacy = ListeningSnapshot.load(), legacy.source != .watchLocal {
            return legacy
        }
        return nil
    }
    #endif

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    #if os(iOS)
    @MainActor
    func publish(_ snapshot: ListeningSnapshot?) {
        hasPublished = true
        summary = snapshot
        sendIfPaired()
    }

    @MainActor
    private func context(for session: WCSession) throws -> [String: Any] {
        let previous = session.applicationContext
        // 冷启动时缓存可能还不可读，先保留系统记住的上一份快照。
        if !hasPublished, summary == nil, previous[Self.snapshotKey] is Data { return previous }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let payload = try summary.map { try encoder.encode($0) } ?? Data()
        if previous[Self.snapshotKey] as? Data == payload, previous[Self.revisionKey] is Date {
            return previous
        }
        let context: [String: Any] = [Self.snapshotKey: payload, Self.revisionKey: Date()]
        do {
            try session.updateApplicationContext(context)
        } catch {
            print("Listening Watch context: \(error.localizedDescription)")
        }
        return context
    }

    @MainActor
    private func sendIfPaired() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        do {
            _ = try context(for: session)
        } catch {
            print("Listening Watch sync: \(error.localizedDescription)")
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                 replyHandler: @escaping ([String: Any]) -> Void) {
        guard message[Self.requestKey] as? Bool == true else { replyHandler([:]); return }
        Task { @MainActor in
            do {
                replyHandler(try context(for: session))
            } catch {
                print("Listening Watch reply: \(error.localizedDescription)")
                replyHandler([:])
            }
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in sendIfPaired() }
    }
    #elseif os(watchOS)
    @MainActor
    func requestSummary() {
        guard requestStatus != .syncing else { return }
        guard WCSession.isSupported() else {
            requestStatus = .unavailable
            return
        }
        let session = WCSession.default
        requestStatus = .syncing
        if session.activationState == .activated {
            requestSummary(from: session)
        } else {
            requestingAfterActivation = true
            session.activate()
        }
    }

    @MainActor
    private func requestSummary(from session: WCSession) {
        guard session.isReachable else {
            _ = apply(session.receivedApplicationContext)
            requestStatus = .unavailable
            return
        }
        session.sendMessage([Self.requestKey: true], replyHandler: { context in
            Task { @MainActor in
                self.requestStatus = self.apply(context) ? .synced : .failed
            }
        }, errorHandler: { error in
            Task { @MainActor in
                print("Listening Watch request: \(error.localizedDescription)")
                self.requestStatus = session.isReachable ? .failed : .unavailable
            }
        })
    }

    @MainActor
    @discardableResult
    func syncActiveWidgetSnapshot(watchLocal: ListeningSnapshot?, now: Date = Date()) -> Bool {
        let preferred = ListeningSnapshot.selectPreferred(phone: summary, watchLocal: watchLocal, now: now)
        do {
            if let preferred {
                try preferred.save()
            } else {
                try ListeningSnapshot.clear()
            }
            WidgetCenter.shared.reloadAllTimelines()
            return true
        } catch {
            print("Listening Watch widget snapshot: \(error.localizedDescription)")
            return false
        }
    }

    @MainActor
    private func apply(_ context: [String: Any]) -> Bool {
        guard let data = context[Self.snapshotKey] as? Data else { return false }
        let revision = context[Self.revisionKey] as? Date
        let defaults = UserDefaults.standard
        // 后台上下文可能比主动同步的回包晚到，只应用较新的已标记快照。
        if let revision, let lastRevision = defaults.object(forKey: Self.lastRevisionKey) as? Date,
           revision < lastRevision || (revision == lastRevision && (summary != nil || data.isEmpty)) {
            return true
        }
        do {
            let nextPhoneSummary: ListeningSnapshot?
            if data.isEmpty {
                try ListeningSnapshot.clear(filename: Self.phoneSnapshotFilename)
                nextPhoneSummary = nil
            } else {
                var snapshot = try JSONDecoder().decode(ListeningSnapshot.self, from: data)
                if snapshot.source == nil { snapshot.source = .phone }
                try snapshot.save(filename: Self.phoneSnapshotFilename)
                nextPhoneSummary = snapshot
            }
            summary = nextPhoneSummary
            let watchLocal = localSnapshotProvider?()
            // 仅当共享表盘容器写入成功后才推进版本标记并回报同步成功，防止静默丢数据。
            guard syncActiveWidgetSnapshot(watchLocal: watchLocal) else { return false }
            defaults.set(revision, forKey: Self.lastRevisionKey)
            return true
        } catch {
            print("Listening Watch snapshot: \(error.localizedDescription)")
            return false
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        Task { @MainActor in _ = apply(applicationContext) }
    }
    #endif

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        #if os(iOS)
        guard activationState == .activated else { return }
        Task { @MainActor in sendIfPaired() }
        #elseif os(watchOS)
        Task { @MainActor in
            let shouldRequest = requestingAfterActivation
            requestingAfterActivation = false
            guard activationState == .activated else {
                if shouldRequest { requestStatus = .unavailable }
                return
            }
            _ = apply(session.receivedApplicationContext)
            if shouldRequest { requestSummary(from: session) }
        }
        #endif
    }
}
