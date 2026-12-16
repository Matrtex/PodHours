// 应用锁解锁遮罩与设置表单界面。

import SwiftUI
#if os(macOS)
import AppKit
#endif

@MainActor
struct AppLockGate<Content: View>: View {
    @ObservedObject var lock: AppLock
    var allowPerTabLock: Bool = false
    var allowWorkspaceScopeLock: Bool = false
    @Environment(\.scenePhase) private var phase
    @ViewBuilder let content: () -> Content

    private var blocksFullScreen: Bool {
        if allowPerTabLock { return lock.requiresFullScreenLock }
        if allowWorkspaceScopeLock { return !lock.ready || (lock.protectsWorkspace && lock.scope == .app) }
        return lock.protectsWorkspace
    }

    var body: some View {
        Group {
            if blocksFullScreen {
                AppUnlockView()
            } else {
                content()
                    .opacity(lock.enabled && phase != .active ? 0 : 1)
                    .disabled(lock.enabled && phase != .active)
                    .accessibilityHidden(lock.enabled && phase != .active)
            }
        }
        .environmentObject(lock)
        .task { lock.foreground() }
        .task(id: lock.sessionDeadline) {
            if let deadline = lock.sessionDeadline { await lock.expireSession(deadline) }
        }
        .onChange(of: phase) { value in
            if value == .background { lock.background() }
            if value == .active { lock.foreground() }
        }
        #if os(macOS)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            if !lock.authenticating { lock.background() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            lock.foreground()
        }
        #endif
    }
}

@MainActor
struct AppUnlockView: View {
    var protectedTab: AppLock.ProtectedTab? = nil
    var customHeading: String? = nil
    @Environment(\.locale) private var locale
    @EnvironmentObject private var lock: AppLock
    @State private var pin = ""
    @State private var showsTools = false
    @FocusState private var enteringPIN: Bool

    private func t(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    private var headingText: String {
        if let customHeading { return customHeading }
        if let protectedTab { return L10n.format("解锁「%@」", language: locale.identifier, protectedTab.title) }
        return t("解锁 PodsStats")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(.largeTitle))
                    .foregroundStyle(.teal)
                    .accessibilityHidden(true)
                Text(headingText).font(.headline)
                #if !os(watchOS)
                if lock.deviceEnabled {
                    Button {
                        enteringPIN = false
                        Task { await lock.verifyDevice() }
                    } label: {
                        Label(t("系统身份验证"), systemImage: "person.badge.key")
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .disabled(lock.authenticating)
                }
                #endif
                if lock.hasPIN {
                    TimelineView(.periodic(from: .now, by: 1)) { time in
                        if let retry = lock.retryAt, retry > time.date {
                            Text(L10n.format("%lld 秒后可重试", language: locale.identifier,
                                             Int64(ceil(retry.timeIntervalSince(time.date)))))
                                .font(.footnote)
                        } else {
                            AppPINField(title: "四位数字 PIN", value: $pin)
                                .focused($enteringPIN)
                                .onSubmit(unlock)
                            Button(t("解锁"), action: unlock)
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                                .disabled(!AppLock.isPIN(pin))
                        }
                    }
                    .disabled(lock.authenticating)
                }
                if !lock.ready {
                    Button(t("重试")) { lock.read() }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                }
                AppLockMessage()
                if lock.ready && lock.scope == .listening && protectedTab == nil && customHeading == nil {
                    Button {
                        showsTools = true
                    } label: {
                        Label(t("耳机工具"), systemImage: "headphones")
                    }
                    .buttonStyle(.borderless)
                }
            }
            .frame(maxWidth: 320)
            .padding()
            .frame(maxWidth: .infinity)
        }
        #if !os(watchOS)
        .defaultScrollAnchorCompat()
        #endif
        .sheet(isPresented: $showsTools) {
            NavigationStack {
                HeadphoneChecksView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(t("关闭")) { showsTools = false }
                        }
                    }
            }
        }
    }

    private func unlock() {
        guard AppLock.isPIN(pin) else { return }
        lock.unlock(pin: pin)
        pin = ""
    }
}

@MainActor
struct AppLockSettings: View {
    @Environment(\.locale) private var locale
    @EnvironmentObject private var lock: AppLock
    @State private var editingPIN = false
    @State private var pin = ""
    @State private var confirmation = ""

    private func t(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    var body: some View {
        Group {
            // 若「个人」标签页未上锁，进入应用锁设置前仍须验证身份，防止绕过关闭应用锁。
            if lock.protectsWorkspace {
                AppUnlockView(customHeading: t("解锁以管理应用锁"))
            } else {
                settingsForm
            }
        }
        .navigationTitle(t("应用锁"))
        .onDisappear(perform: finishEditing)
    }

    private var settingsForm: some View {
        Form {
            #if !os(watchOS)
            Section {
                Toggle(t("系统身份验证"), isOn: Binding(
                    get: { lock.deviceEnabled },
                    set: { enabled in
                        if enabled { Task { await lock.verifyDevice(enabling: true) } }
                        else { lock.removeDevice() }
                    }
                ))
                .disabled(lock.authenticating || (!lock.deviceEnabled && !lock.canUseDevice))
            }
            #endif
            Section {
                if editingPIN {
                    AppPINField(title: "四位数字 PIN", value: $pin)
                    AppPINField(title: "确认 PIN", value: $confirmation)
                    Button(t("保存 PIN")) {
                        if lock.setPIN(pin) { finishEditing() }
                    }
                    .disabled(!AppLock.isPIN(pin) || pin != confirmation)
                    Button(t("取消"), role: .cancel, action: finishEditing)
                } else {
                    Button(t(lock.hasPIN ? "更改 PIN" : "设置 PIN")) { editingPIN = true }
                    if lock.hasPIN {
                        Button(t("移除 PIN"), role: .destructive) { lock.removePIN() }
                    }
                }
            }
            if lock.enabled {
                #if os(iOS)
                Section {
                    ForEach(AppLock.ProtectedTab.allCases) { tab in
                        Toggle(isOn: Binding(
                            get: { lock.isTabProtected(tab) },
                            set: { lock.setTabProtected(tab, enabled: $0) }
                        )) {
                            Label(tab.title, systemImage: tab.symbol)
                        }
                    }
                } header: {
                    Text(t("保护范围"))
                } footer: {
                    Text(t("可按底部标签页自由勾选；全部开启时将锁定整个应用，且至少保留一项。"))
                }
                #else
                Section {
                    Picker(t("保护范围"), selection: Binding(
                        get: { lock.scope }, set: { lock.setScope($0) }
                    )) {
                        ForEach(AppLock.Scope.allCases) { scope in
                            Text(t(scope.rawValue)).tag(scope)
                        }
                    }
                }
                #endif
                Section {
                    Picker(t("后台重新上锁"), selection: Binding(
                        get: { lock.relock }, set: { lock.setRelock($0) }
                    )) {
                        ForEach(AppLock.Relock.allCases) { relock in
                            Text(relock.title).tag(relock)
                        }
                    }
                    Picker(t("单次解锁时长"), selection: Binding(
                        get: { lock.sessionSeconds }, set: { lock.setSessionSeconds($0) }
                    )) {
                        ForEach(AppLock.sessionChoices, id: \.self) { seconds in
                            Text(seconds == 0 ? t("不限") : AppLock.Relock.duration(seconds)).tag(seconds)
                        }
                    }
                }
                Button(t("立即锁定")) { lock.lock() }
            }
            AppLockMessage()
        }
    }

    private func finishEditing() {
        editingPIN = false
        pin = ""
        confirmation = ""
    }
}

private struct AppPINField: View {
    let title: String
    @Binding var value: String
    @Environment(\.locale) private var locale

    var body: some View {
        SecureField(L10n.text(title, language: locale.identifier), text: $value)
            #if os(iOS) || os(visionOS)
            .keyboardType(.asciiCapableNumberPad)
            #endif
            .onChange(of: value) { text in
                let digits = text.utf8.filter { (48...57).contains($0) }.prefix(4)
                let normalized = String(decoding: digits, as: UTF8.self)
                if text != normalized { value = normalized }
            }
    }
}

private struct AppLockMessage: View {
    @Environment(\.locale) private var locale
    @EnvironmentObject private var lock: AppLock

    var body: some View {
        if let message = lock.message {
            Text(L10n.text(message, language: locale.identifier)).font(.footnote).foregroundStyle(.secondary)
        }
    }
}

#if !os(watchOS)
private extension View {
    @ViewBuilder
    func defaultScrollAnchorCompat() -> some View {
        if #available(iOS 18, macOS 15, visionOS 2, *) {
            defaultScrollAnchor(.center, for: .alignment)
        } else {
            self
        }
    }
}
#endif
