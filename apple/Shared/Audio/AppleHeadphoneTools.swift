// Apple 耳机头部追踪与空间音频交互检测工具。

#if os(iOS)
import Combine
import CoreMotion
import SwiftUI

struct RememberedAudioOutput: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var lastSeen: Date
}

@MainActor
struct AirPodsToolsSection: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var motion = HeadphoneMotionCheck()

    var body: some View {
        Section("AirPods") {
            Button {
                motion.isChecking ? motion.stop() : motion.start()
            } label: {
                Label(L10n.text(motion.isChecking ? "停止头部动作检测" : "检测头部动作"),
                      systemImage: "gyroscope")
            }

            if motion.isChecking {
                Text(L10n.text("佩戴耳机后，轻轻转头。"))
                    .foregroundStyle(.secondary)
            }

            if let status = motion.status {
                Text(L10n.text(status))
                    .foregroundStyle(.secondary)
            }

            Link(destination: URL(string: "https://support.apple.com/119849")!) {
                Label(L10n.text("Apple 耳塞与密封测试"), systemImage: "ear")
            }
            Link(destination: URL(string: "https://support.apple.com/108918")!) {
                Label(L10n.text("AirPods 聆听模式设置"), systemImage: "waveform")
            }
            Link(destination: URL(string: "https://support.apple.com/102672")!) {
                Label(L10n.text("Apple 清洁指南"), systemImage: "sparkles")
            }
        }
        .onDisappear { motion.stop() }
        .onChange(of: scenePhase) { phase in
            if phase == .background { motion.stop() }
        }
    }
}

@MainActor
private final class HeadphoneMotionCheck: ObservableObject {
    @Published private(set) var isChecking = false
    @Published private(set) var status: String?
    private let manager = CMHeadphoneMotionManager()
    private var timeoutTask: Task<Void, Never>?
    private var activeCheck: UUID?
    private var receivedSamples = false

    func start() {
        stop()
        status = nil
        guard manager.isDeviceMotionAvailable else {
            status = "当前耳机未提供头部动作数据。"
            return
        }
        let check = UUID()
        activeCheck = check
        isChecking = true
        receivedSamples = false

        manager.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
            let rate = sample?.rotationRate
            let moved = rate.map { ($0.x * $0.x + $0.y * $0.y + $0.z * $0.z) > 0.09 } ?? false
            let hasSample = sample != nil
            let failed = error != nil
            Task { @MainActor [weak self] in
                guard let self, self.activeCheck == check else { return }
                if failed {
                    self.finish("无法读取头部动作，请检查系统权限和耳机连接。")
                    return
                }
                if hasSample { self.receivedSamples = true }
                if moved { self.finish("已收到头部转动。") }
            }
        }

        timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, let self else { return }
            self.finish(self.receivedSamples ? "已收到样本，未检测到明显转头。" : "尚未收到耳机动作样本。")
        }
    }

    func stop() {
        timeoutTask?.cancel()
        timeoutTask = nil
        activeCheck = nil
        if manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
        isChecking = false
    }

    private func finish(_ message: String) {
        stop()
        status = message
    }
}
#endif
