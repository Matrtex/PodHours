import QuartzCore
import SwiftUI
import UIKit

/// 用户可选的目标刷新率档位（0 表示自动跟随系统 ProMotion 策略）。
enum DisplayFrameRate: Int, CaseIterable, Identifiable {
    case auto = 0
    case hz120 = 120
    case hz90 = 90
    case hz80 = 80
    case hz60 = 60

    var id: Self { self }

    var title: String {
        switch self {
        case .auto: return L10n.text("自动（ProMotion）")
        case .hz120: return "120 Hz"
        case .hz90: return "90 Hz"
        case .hz80: return "80 Hz"
        case .hz60: return "60 Hz"
        }
    }

    static func availableOptions(maxHz: Int) -> [DisplayFrameRate] {
        let ceiling = max(60, maxHz)
        return allCases.filter { $0 == .auto || $0.rawValue <= ceiling }
    }
}

/// 统一管理 ProMotion 高刷开关与目标帧率窗口，平时自动休眠零后台唤醒。
@MainActor
final class DisplayFrameRateController: ObservableObject {
    static let shared = DisplayFrameRateController()

    @Published private(set) var enabled: Bool = true
    @Published private(set) var selection: DisplayFrameRate = .auto
    @Published private(set) var effectiveMaxHz: Int = 60

    private var displayLink: CADisplayLink?
    private var sleepTask: Task<Void, Never>?

    static var deviceMaxHz: Int {
        let sceneScreen = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?.screen
        return max(60, (sceneScreen ?? UIScreen.main).maximumFramesPerSecond)
    }

    private init() {
        let storedEnabled = UserDefaults.standard.object(forKey: "preferences.highRefreshRateEnabled") as? Bool ?? true
        let storedRate = DisplayFrameRate(rawValue: UserDefaults.standard.integer(forKey: "preferences.preferredRefreshRate")) ?? .auto
        apply(enabled: storedEnabled, selection: storedRate, recordLog: false)
    }

    func apply(enabled: Bool, selection: DisplayFrameRate, recordLog: Bool = true) {
        self.enabled = enabled
        self.selection = selection
        let maxHardware = Self.deviceMaxHz
        let desired = enabled
            ? (selection == .auto ? maxHardware : min(maxHardware, max(60, selection.rawValue)))
            : 60
        effectiveMaxHz = desired
        updateDisplayLinkRange()
        if recordLog {
            DiagnosticsLogger.shared.record(
                .perf,
                category: "Display",
                "刷新率策略更新：高刷=\(enabled ? "开启" : "关闭")，档位=\(selection.title)，实际上限=\(desired)Hz（硬件最高 \(maxHardware)Hz）"
            )
        }
        boostInteraction(duration: 1.4)
    }

    func decorativeInterval(maxDecorativeHz: Int = 8) -> TimeInterval {
        let ceiling = max(1, min(effectiveMaxHz, maxDecorativeHz))
        return 1.0 / Double(ceiling)
    }

    /// 交互滚动或动效瞬间激活高刷驱动窗口，空闲 1.5s 后自动休眠避免空转耗电。
    func boostInteraction(duration: TimeInterval = 1.5) {
        ensureDisplayLink()
        updateDisplayLinkRange()
        displayLink?.isPaused = false
        sleepTask?.cancel()
        sleepTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.displayLink?.isPaused = true
        }
    }

    func suspendForBackground() {
        sleepTask?.cancel()
        sleepTask = nil
        displayLink?.isPaused = true
    }

    private func ensureDisplayLink() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: DisplayLinkProxy.shared, selector: #selector(DisplayLinkProxy.step))
        link.isPaused = true
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func updateDisplayLinkRange() {
        guard let link = displayLink else { return }
        let maxHardware = Float(Self.deviceMaxHz)
        let target = Float(effectiveMaxHz)
        if !enabled {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        } else if selection == .auto {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: maxHardware, preferred: maxHardware)
        } else {
            let clamped = min(maxHardware, max(60, target))
            let minBound = clamped >= 110 ? Float(80) : Float(60)
            link.preferredFrameRateRange = CAFrameRateRange(minimum: minBound, maximum: clamped, preferred: clamped)
        }
    }
}

private final class DisplayLinkProxy: NSObject {
    static let shared = DisplayLinkProxy()
    @objc func step() {}
}
