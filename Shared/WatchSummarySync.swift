import Combine
import Foundation
import WatchConnectivity
import WidgetKit

final class WatchSummarySync: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchSummarySync()
    private static let snapshotKey = "listeningSnapshot"
    @Published private(set) var summary = ListeningSnapshot.load()

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    #if os(iOS)
    @MainActor
    func publish(_ snapshot: ListeningSnapshot?) {
        summary = snapshot
        sendIfPaired()
    }

    @MainActor
    private func sendIfPaired() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        do {
            let payload = try summary.map { try JSONEncoder().encode($0) } ?? Data()
            guard session.applicationContext[Self.snapshotKey] as? Data != payload else { return }
            try session.updateApplicationContext([Self.snapshotKey: payload])
        } catch {
            print("Listening Watch sync: \(error.localizedDescription)")
        }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in sendIfPaired() }
    }
    #else
    private func read(_ data: Data) {
        Task { @MainActor in
            do {
                if data.isEmpty {
                    try ListeningSnapshot.clear()
                    summary = nil
                } else {
                    let snapshot = try JSONDecoder().decode(ListeningSnapshot.self, from: data)
                    try snapshot.save()
                    summary = snapshot
                }
                WidgetCenter.shared.reloadAllTimelines()
            } catch {
                print("Listening Watch snapshot: \(error.localizedDescription)")
            }
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let data = applicationContext[Self.snapshotKey] as? Data { read(data) }
    }
    #endif

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        guard activationState == .activated else { return }
        #if os(iOS)
        Task { @MainActor in sendIfPaired() }
        #else
        if let data = session.receivedApplicationContext[Self.snapshotKey] as? Data { read(data) }
        #endif
    }
}
