// iOS 系统权限状态汇总与跳转设置辅助。

import ActivityKit
import Combine
import CoreMotion
import HealthKit
import Photos
import UIKit
import UserNotifications

enum AppPermission: String, CaseIterable {
    case listening = "耳机音频暴露"
    case correlation = "健康关联分析"
    case notifications = "每日总结通知"
    case photos = "保存到相册"
    case motion = "耳机头部动作"
    case liveActivities = "实时活动"

    enum Status: String {
        case pending = "待申请"
        case allowed = "已允许"
        case limited = "部分允许"
        case denied = "已拒绝"
        case restricted = "受系统限制"
        case requested = "已申请"
        case unavailable = "暂不可用"
        case disconnected = "请先连接兼容耳机"
        case unknown = "无法检查"
    }

    var healthTypes: Set<HKObjectType> {
        switch self {
        case .listening:
            guard let type = HealthKitReader.exposureType else { return [] }
            return [type]
        case .correlation: return HealthCorrelationReader.readTypes
        default: return []
        }
    }
}

/// 只在权限页存活期间维护系统状态，避免把授权结果写入偏好或备份。
@MainActor
final class AppPermissions: ObservableObject {
    @Published private(set) var statuses: [AppPermission: AppPermission.Status] = [:]
    @Published private(set) var errors: [AppPermission: String] = [:]
    @Published private(set) var checkedAt: Date?
    private let healthStore = HKHealthStore()
    private let motion = CMHeadphoneMotionManager()

    func check() async {
        var results: [AppPermission: AppPermission.Status] = [:]
        var failures: [AppPermission: String] = [:]
        for feature in AppPermission.allCases {
            guard !Task.isCancelled else { return }
            do {
                results[feature] = try await status(for: feature)
            } catch {
                results[feature] = .unknown
                failures[feature] = error.localizedDescription
            }
        }
        guard !Task.isCancelled else { return }
        statuses = results
        errors = failures
        checkedAt = Date()
    }

    private func status(for feature: AppPermission) async throws -> AppPermission.Status {
        switch feature {
        case .listening, .correlation:
            guard HKHealthStore.isHealthDataAvailable(), !feature.healthTypes.isEmpty else { return .unavailable }
            // HealthKit 只公开是否还需询问，无法判断用户对读取请求的选择。
            switch try await healthStore.statusForAuthorizationRequest(toShare: [], read: feature.healthTypes) {
            case .shouldRequest: return .pending
            case .unnecessary: return .requested
            case .unknown: return .unknown
            @unknown default: return .unknown
            }
        case .notifications:
            switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
            case .notDetermined: return .pending
            case .authorized: return .allowed
            case .provisional, .ephemeral: return .limited
            case .denied: return .denied
            @unknown default: return .unknown
            }
        case .photos:
            switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
            case .notDetermined: return .pending
            case .authorized: return .allowed
            case .limited: return .limited
            case .restricted: return .restricted
            case .denied: return .denied
            @unknown default: return .unknown
            }
        case .motion:
            switch CMHeadphoneMotionManager.authorizationStatus() {
            case .notDetermined: return motion.isDeviceMotionAvailable ? .pending : .disconnected
            case .authorized: return .allowed
            case .restricted: return .restricted
            case .denied: return .denied
            @unknown default: return .unknown
            }
        case .liveActivities:
            guard #available(iOS 16.2, *) else { return .unavailable }
            return ActivityAuthorizationInfo().areActivitiesEnabled ? .allowed : .denied
        }
    }

    /// 合并同一批健康项目，按顺序等待各系统弹窗。单项失败继续处理其余项目。
    func request(_ features: [AppPermission]) async {
        await check()
        let pending = features.filter { statuses[$0] == .pending }
        let health = pending.filter { !$0.healthTypes.isEmpty }
        var failures: [AppPermission: String] = [:]
        for feature in pending {
            do {
                // 系统弹窗关闭与 App 恢复活跃可能发生在不同的时刻。
                while UIApplication.shared.applicationState == .inactive {
                    try await Task.sleep(for: .milliseconds(100))
                }
                guard !Task.isCancelled, UIApplication.shared.applicationState == .active else { return }
                switch feature {
                case .listening, .correlation:
                    guard feature == health.first else { continue }
                    let types = Set(health.flatMap { $0.healthTypes })
                    try await healthStore.requestAuthorization(toShare: [], read: types)
                case .notifications:
                    try await ListeningReminder.shared.requestAuthorizationIfNeeded()
                case .photos:
                    _ = await Self.requestPhotoAccess()
                case .motion:
                    try await requestHeadphoneMotion()
                case .liveActivities:
                    break
                }
            } catch is CancellationError {
                return
            } catch {
                let affected = health.contains(feature) ? health : [feature]
                for item in affected { failures[item] = error.localizedDescription }
            }
        }
        guard !Task.isCancelled else { return }
        await check()
        guard !Task.isCancelled else { return }
        for feature in pending where statuses[feature] == .pending && failures[feature] == nil {
            failures[feature] = L10n.text("未收到授权结果，请重试。")
        }
        errors.merge(failures) { _, failure in failure }
    }

    static func requestPhotoAccess() async -> PHAuthorizationStatus {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        return status == .notDetermined ? await PHPhotoLibrary.requestAuthorization(for: .addOnly) : status
    }

    private func requestHeadphoneMotion() async throws {
        guard motion.isDeviceMotionAvailable, CMHeadphoneMotionManager.authorizationStatus() == .notDetermined else { return }
        // Core Motion 通过启动更新触发询问，只等待授权结果，不读取或保存动作样本。
        motion.startDeviceMotionUpdates()
        defer { motion.stopDeviceMotionUpdates() }
        let deadline = ContinuousClock.now + .seconds(15)
        while CMHeadphoneMotionManager.authorizationStatus() == .notDetermined && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(200))
        }
    }
}
