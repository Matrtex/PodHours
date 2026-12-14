// 应用内运行诊断日志采集器与热状态/内存监控。

import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// 诊断日志级别，用于筛选运行时行为与性能耗时轨迹。
enum DiagnosticLevel: String, CaseIterable, Identifiable, Codable {
    case info = "INFO"
    case perf = "PERF"
    case warn = "WARN"
    case error = "ERROR"

    var id: Self { self }

    var tint: Color {
        switch self {
        case .info: return ListeningTheme.blue
        case .perf: return ListeningTheme.mint
        case .warn: return ListeningTheme.amber
        case .error: return ListeningTheme.rose
        }
    }
}

struct DiagnosticEntry: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let level: DiagnosticLevel
    let category: String
    let message: String

    init(level: DiagnosticLevel, category: String, message: String) {
        self.id = UUID()
        self.timestamp = Date()
        self.level = level
        self.category = category
        self.message = message
    }
}

/// 线程安全轻量诊断日志中心：保留最近 400 条本机运行日志，用于排查真机发热、读取耗时与异常报错。
@MainActor
final class DiagnosticsLogger: ObservableObject {
    static let shared = DiagnosticsLogger()

    @Published private(set) var entries: [DiagnosticEntry] = []
    @Published private(set) var lastHealthLoadMs: Int = 0
    @Published private(set) var lastStatsComputeMs: Int = 0
    @Published private(set) var lastSampleCount: Int = 0
    @Published private(set) var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    @Published private(set) var isLowPowerMode: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Published private(set) var residentMemoryMB: Double = 0

    var shouldPauseDecorativeMotion: Bool {
        isLowPowerMode || thermalState == .serious || thermalState == .critical
    }

    private let maxEntries = 400
    private var observers: [NSObjectProtocol] = []

    private init() {
        let thermalObs = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let next = ProcessInfo.processInfo.thermalState
                self.thermalState = next
                self.record(.perf, category: "Thermal", "设备温控状态变更：\(Self.thermalLabel(next))")
            }
        }
        let powerObs = NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let next = ProcessInfo.processInfo.isLowPowerModeEnabled
                self.isLowPowerMode = next
                self.record(.perf, category: "Power", "系统低电量模式：\(next ? "开启（已暂停装饰动效）" : "关闭")")
            }
        }
        observers = [thermalObs, powerObs]
        refreshSystemMetrics()
        record(.info, category: "Boot", "App 启动，版本 \(Self.appVersion) · 温控：\(Self.thermalLabel(thermalState))")
    }

    deinit {
        for obs in observers { NotificationCenter.default.removeObserver(obs) }
    }

    func record(_ level: DiagnosticLevel = .info, category: String, _ message: String) {
        let entry = DiagnosticEntry(level: level, category: category, message: message)
        entries.append(entry)
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
    }

    nonisolated static func log(_ level: DiagnosticLevel = .info, category: String, _ message: String) {
        Task { @MainActor in
            DiagnosticsLogger.shared.record(level, category: category, message)
        }
    }

    func updateHealthMetrics(sampleCount: Int, readMs: Int, computeMs: Int) {
        lastSampleCount = sampleCount
        lastHealthLoadMs = readMs
        lastStatsComputeMs = computeMs
        refreshSystemMetrics()
        record(.perf, category: "HealthKit",
               "读取 \(sampleCount) 条记录（HealthKit \(readMs) ms，统计计算 \(computeMs) ms，内存 \(String(format: "%.1f", residentMemoryMB)) MB）")
    }

    func refreshSystemMetrics() {
        let nextThermal = ProcessInfo.processInfo.thermalState
        if thermalState != nextThermal { thermalState = nextThermal }
        let nextLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        if isLowPowerMode != nextLowPower { isLowPowerMode = nextLowPower }
        let nextMemory = (Self.currentResidentMemoryMB() * 10).rounded() / 10
        if residentMemoryMB != nextMemory { residentMemoryMB = nextMemory }
    }

    func clear() {
        entries.removeAll()
        record(.info, category: "System", "已清空历史诊断日志")
    }

    // 复用线程/主线程日期格式化器，避免在反馈输入与日志导出时高频重建 Formatter 对象
    private static let isoFormatter = ISO8601DateFormatter()
    private static let shortTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    /// 生成界面配置快照文本，便于只读导出与懒分享而不持有 Preferences 引用。
    static func configSummary(for preferences: Preferences) -> String {
        "主题=\(preferences.theme.rawValue), 风格=\(preferences.uiStyle.rawValue), 关闭花里胡哨=\(preferences.minimalEffects), 首页动效=\(preferences.homeMotion.rawValue)"
    }

    /// 纯只读导出诊断文本：严禁在内部修改 @Published 状态，避免在 SwiftUI body 中触发无限重绘死循环。
    func exportText(preferences: Preferences? = nil) -> String {
        exportText(configSummary: preferences.map(Self.configSummary(for:)))
    }

    func exportText(configSummary: String?) -> String {
        let currentThermal = ProcessInfo.processInfo.thermalState
        let currentMemory = Self.currentResidentMemoryMB()
        let iso = Self.isoFormatter
        var lines: [String] = [
            "=== PodHours / PodsStats 诊断日志报告 ===",
            "导出时间: \(iso.string(from: Date()))",
            "应用版本: \(Self.appVersion)",
            "系统信息: \(Self.deviceSummary)",
            "温控状态: \(Self.thermalLabel(currentThermal)) | 低电量模式: \(ProcessInfo.processInfo.isLowPowerModeEnabled ? "开启" : "关闭")",
            "驻留内存: \(String(format: "%.1f", currentMemory)) MB",
            "最近样本: \(lastSampleCount) 条 | 读取耗时: \(lastHealthLoadMs) ms | 计算耗时: \(lastStatsComputeMs) ms",
        ]
        if let configSummary, !configSummary.isEmpty {
            lines.append("界面配置: \(configSummary)")
        }
        lines.append("----------------------------------------")
        for item in entries {
            lines.append("[\(iso.string(from: item.timestamp))] [\(item.level.rawValue)] [\(item.category)] \(item.message)")
        }
        return lines.joined(separator: "\n")
    }

    /// 导出适用于 GitHub Issue URL 预填的脱敏精简摘要（控制字符长度，不携带个人健康数据）。
    func feedbackExcerpt(preferences: Preferences? = nil, maxLength: Int = 1100) -> String {
        let timeFormatter = Self.shortTimeFormatter
        var lines = [
            "```text",
            "Thermal: \(thermalState.rawValue) | Mem: \(String(format: "%.1f", residentMemoryMB)) MB | LowPower: \(ProcessInfo.processInfo.isLowPowerModeEnabled)",
            "Samples: \(lastSampleCount) | Read: \(lastHealthLoadMs)ms | Compute: \(lastStatsComputeMs)ms",
        ]
        if let preferences {
            lines.append("Prefs: theme=\(preferences.theme.rawValue), ui=\(preferences.uiStyle.rawValue), minimal=\(preferences.minimalEffects)")
        }
        for item in entries.suffix(12) {
            lines.append("[\(timeFormatter.string(from: item.timestamp))] [\(item.level.rawValue)] \(item.category): \(item.message)")
        }
        lines.append("```")
        let joined = lines.joined(separator: "\n")
        if joined.count <= maxLength { return joined }
        return String(joined.prefix(max(0, maxLength - 8))) + "\n...\n```"
    }

    static func thermalLabel(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return L10n.text("正常（凉爽）")
        case .fair: return L10n.text("微温")
        case .serious: return L10n.text("发热（已自动降频动效）")
        case .critical: return L10n.text("严重过热（已暂停动画）")
        @unknown default: return L10n.text("未知")
        }
    }

    private static var appVersion: String {
        let ver = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
        return "\(ver) (\(build))"
    }

    private static var deviceSummary: String {
        #if canImport(UIKit)
        return "\(UIDevice.current.model) · \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #else
        return ProcessInfo.processInfo.operatingSystemVersionString
        #endif
    }

    private static func currentResidentMemoryMB() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let kerr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard kerr == KERN_SUCCESS else { return 0 }
        return Double(info.resident_size) / 1_048_576.0
    }
}
