// 全 Apple 端应用锁核心状态机（Keychain 加盐 PIN、生物识别与按标签页保护）。

import CryptoKit
#if !os(watchOS)
import LocalAuthentication
#endif
import Security
import SwiftUI
#if os(iOS) || os(watchOS)
import WidgetKit
#endif

/// 每台设备独立保存应用锁，尝试次数也随钥匙串记录持久化。
@MainActor
final class AppLock: ObservableObject {
    enum Scope: String, CaseIterable, Identifiable, Codable {
        case app = "整个应用"
        case listening = "仅聆听工作台"

        var id: Self { self }
    }

    /// 按底部导航标签页划分的受保护范围（全部勾选时等同锁定整个应用）。
    enum ProtectedTab: String, CaseIterable, Identifiable, Codable {
        case today
        case reports
        case devices
        case profile

        var id: Self { self }

        var title: String {
            switch self {
            case .today: return L10n.text("概览")
            case .reports: return L10n.text("统计")
            case .devices: return L10n.text("设备")
            case .profile: return L10n.text("个人")
            }
        }

        var symbol: String {
            switch self {
            case .today: return "square.grid.2x2"
            case .reports: return "chart.bar.fill"
            case .devices: return "headphones"
            case .profile: return "person.crop.circle"
            }
        }
    }

    enum Relock: Int, CaseIterable, Identifiable, Codable {
        case immediate = 0, halfMinute = 30, minute = 60, fiveMinutes = 300, fifteenMinutes = 900, never = -1

        var id: Self { self }
        var title: String {
            switch self {
            case .immediate: return L10n.text("立即")
            case .never: return L10n.text("仅冷启动")
            default: return Self.duration(rawValue)
            }
        }

        static func duration(_ seconds: Int) -> String {
            seconds < 60 ? L10n.format("%lld 秒", Int64(seconds)) : L10n.format("%lld 分钟", Int64(seconds / 60))
        }
    }

    private struct Configuration: Codable {
        var device = false
        var salt: UUID?
        var digest: Data?
        var failures = 0
        var retryAt: Date?
        var scope: Scope?
        var protectedTabs: [ProtectedTab]?
        var relock: Relock?
        var sessionSeconds: Int?

        var enabled: Bool { device || digest != nil }
    }

    private static let key = "privacy.appLock.enabled"
    private var configuration = Configuration()
    #if !os(watchOS)
    private var context: LAContext?
    #endif
    @Published private(set) var unlocked = false
    @Published private(set) var ready = false
    @Published private(set) var authenticating = false
    @Published private(set) var sessionDeadline: ContinuousClock.Instant?
    @Published var message: String?
    private var backgroundedAt: ContinuousClock.Instant?
    private var unlockedAt: ContinuousClock.Instant?

    var protectsWorkspace: Bool {
        !ready || (configuration.enabled && (!unlocked || sessionDeadline.map { $0 <= ContinuousClock.now } == true))
    }
    var enabled: Bool { configuration.enabled }
    var hasPIN: Bool { configuration.digest != nil }
    var deviceEnabled: Bool { configuration.device }
    var retryAt: Date? { configuration.retryAt }
    var scope: Scope { configuration.scope ?? .app }
    var protectedTabs: Set<ProtectedTab> {
        if let saved = configuration.protectedTabs, !saved.isEmpty {
            return Set(saved)
        }
        // 向后兼容旧版「仅聆听工作台 / 整个应用」配置。
        if configuration.scope == .listening {
            return [.today, .reports]
        }
        return Set(ProtectedTab.allCases)
    }
    var protectsAllTabs: Bool { protectedTabs.count == ProtectedTab.allCases.count }
    var requiresFullScreenLock: Bool { !ready || (protectsWorkspace && protectsAllTabs) }
    var relock: Relock { configuration.relock ?? .immediate }
    var sessionSeconds: Int { configuration.sessionSeconds ?? 0 }
    static let sessionChoices = [0, 60, 300, 900, 1800, 3600]

    func isTabProtected(_ tab: ProtectedTab) -> Bool {
        protectedTabs.contains(tab)
    }

    func isTabLocked(_ tab: ProtectedTab) -> Bool {
        protectsWorkspace && isTabProtected(tab)
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "\(Bundle.main.bundleIdentifier ?? "PodsStats").privacy",
            kSecAttrAccount as String: "app-lock"
        ]
    }

    func read() {
        guard !ready else { return }
        var lookup = query
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var value: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &value)
        // 未开启应用锁时，若无钥匙串记录或未签名调试环境缺少钥匙串权限，直接放行避免锁死主界面。
        if (status == errSecItemNotFound || status == errSecMissingEntitlement) && !UserDefaults.standard.bool(forKey: Self.key) {
            ready = true
            syncWidgetPrivacyLock()
            return
        }
        guard status == errSecSuccess, let data = value as? Data,
              let saved = try? JSONDecoder().decode(Configuration.self, from: data) else {
            message = "应用锁设置暂时无法读取。"
            return
        }
        configuration = saved
        message = nil
        ready = true
        syncWidgetPrivacyLock()
    }

    @discardableResult
    private func save(_ updated: Configuration) -> Bool {
        guard let data = try? JSONEncoder().encode(updated) else { return false }
        let values: [String: Any] = [kSecValueData as String: data]
        var status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            var item = query.merging(values) { _, new in new }
            #if !os(macOS)
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            #endif
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else {
            message = "应用锁设置暂时无法保存。"
            return false
        }
        configuration = updated
        UserDefaults.standard.set(updated.enabled, forKey: Self.key)
        message = nil
        syncWidgetPrivacyLock()
        objectWillChange.send()
        return true
    }

    /// 启用整个应用锁并处于锁定状态时，同步通知表盘与小组件隐藏健康明文数值。
    private func syncWidgetPrivacyLock() {
        #if os(iOS) || os(watchOS)
        let shouldHide = ready && enabled && requiresFullScreenLock
        if ListeningSnapshot.isWidgetPrivacyLocked() != shouldHide {
            ListeningSnapshot.saveWidgetPrivacyLocked(shouldHide)
            WidgetCenter.shared.reloadAllTimelines()
        }
        #endif
    }

    func lock() {
        #if !os(watchOS)
        context?.invalidate()
        context = nil
        #endif
        authenticating = false
        unlocked = false
        unlockedAt = nil
        sessionDeadline = nil
        message = nil
        syncWidgetPrivacyLock()
    }

    func background() {
        guard enabled, backgroundedAt == nil else { return }
        backgroundedAt = ContinuousClock.now
        if relock == .immediate { lock() }
    }

    func foreground() {
        if let backgroundedAt, relock != .never,
           backgroundedAt.advanced(by: .seconds(relock.rawValue)) <= ContinuousClock.now { lock() }
        backgroundedAt = nil
        if let sessionDeadline, sessionDeadline <= ContinuousClock.now { lock() }
        read()
    }

    func expireSession(_ deadline: ContinuousClock.Instant) async {
        do { try await ContinuousClock().sleep(until: deadline) } catch { return }
        if sessionDeadline == deadline { lock() }
    }

    private func beginSession() {
        backgroundedAt = nil
        unlockedAt = ContinuousClock.now
        unlocked = true
        updateDeadline()
        syncWidgetPrivacyLock()
    }

    private func updateDeadline() {
        sessionDeadline = enabled && sessionSeconds > 0 ? unlockedAt?.advanced(by: .seconds(sessionSeconds)) : nil
    }

    func setScope(_ scope: Scope) {
        guard !protectsWorkspace else { return }
        var updated = configuration
        updated.scope = scope
        updated.protectedTabs = scope == .listening ? [.today, .reports] : ProtectedTab.allCases
        save(updated)
    }

    func setTabProtected(_ tab: ProtectedTab, enabled isProtected: Bool) {
        guard !protectsWorkspace else { return }
        var next = protectedTabs
        if isProtected {
            next.insert(tab)
        } else {
            guard next.count > 1 else {
                message = "请至少保留一个受保护的标签页。"
                return
            }
            next.remove(tab)
        }
        let ordered = ProtectedTab.allCases.filter { next.contains($0) }
        var updated = configuration
        updated.protectedTabs = ordered
        updated.scope = ordered.count == ProtectedTab.allCases.count ? .app : .listening
        save(updated)
    }

    func setRelock(_ relock: Relock) {
        guard !protectsWorkspace else { return }
        var updated = configuration
        updated.relock = relock
        save(updated)
    }

    func setSessionSeconds(_ seconds: Int) {
        guard !protectsWorkspace, Self.sessionChoices.contains(seconds) else { return }
        var updated = configuration
        updated.sessionSeconds = seconds
        if save(updated) { updateDeadline() }
    }

    static func isPIN(_ value: String) -> Bool {
        value.utf8.count == 4 && value.utf8.allSatisfy { (48...57).contains($0) }
    }

    private static func digest(_ pin: String, salt: UUID) -> Data {
        Data(SHA256.hash(data: Data((salt.uuidString + pin).utf8)))
    }

    func setPIN(_ pin: String) -> Bool {
        guard !protectsWorkspace, Self.isPIN(pin) else { return false }
        var updated = configuration
        let salt = UUID()
        updated.salt = salt
        updated.digest = Self.digest(pin, salt: salt)
        updated.failures = 0
        updated.retryAt = nil
        guard save(updated) else { return false }
        beginSession()
        return true
    }

    func removePIN() {
        guard !protectsWorkspace else { return }
        var updated = configuration
        updated.salt = nil
        updated.digest = nil
        updated.retryAt = nil
        updated.failures = 0
        save(updated)
    }

    func unlock(pin: String) {
        guard Self.isPIN(pin), let salt = configuration.salt, let digest = configuration.digest,
              configuration.retryAt.map({ $0 <= Date() }) ?? true else { return }
        var updated = configuration
        let candidate = Self.digest(pin, salt: salt)
        let difference = zip(candidate, digest).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) }
        if candidate.count == digest.count && difference == 0 {
            updated.failures = 0
            updated.retryAt = nil
            if save(updated) { beginSession() }
        } else {
            updated.failures = min(updated.failures + 1, 20)
            if updated.failures >= 5 {
                updated.retryAt = Date().addingTimeInterval(updated.failures >= 10 ? 300 : 30)
            }
            if save(updated) { message = "PIN 不正确。" }
        }
    }

    #if !os(watchOS)
    var canUseDevice: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    func verifyDevice(enabling: Bool = false) async {
        guard !authenticating, (enabling ? !protectsWorkspace : configuration.device) else { return }
        let attempt = LAContext()
        guard attempt.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
            message = "系统身份验证不可用。"
            return
        }
        context = attempt
        authenticating = true
        message = nil
        do {
            let valid = try await attempt.evaluatePolicy(.deviceOwnerAuthentication,
                                                         localizedReason: L10n.text("验证身份以访问聆听记录"))
            guard context === attempt else { return }
            if valid, enabling {
                var updated = configuration
                updated.device = true
                if save(updated) { beginSession() }
            } else if valid {
                beginSession()
            }
        } catch {
            guard context === attempt else { return }
            let code = (error as? LAError)?.code
            if code != .userCancel && code != .systemCancel && code != .appCancel {
                message = "系统身份验证失败。"
            }
        }
        context = nil
        authenticating = false
    }

    func removeDevice() {
        guard !protectsWorkspace else { return }
        var updated = configuration
        updated.device = false
        save(updated)
    }
    #endif
}
