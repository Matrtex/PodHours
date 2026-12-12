import SwiftUI
#if os(macOS)
import AppKit
#endif

@MainActor
struct AppLockGate<Content: View>: View {
    @ObservedObject var lock: AppLock
    @Environment(\.scenePhase) private var phase
    @ViewBuilder let content: () -> Content

    var body: some View {
        Group {
            if lock.protectsWorkspace {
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
private struct AppUnlockView: View {
    @EnvironmentObject private var lock: AppLock
    @State private var pin = ""
    @State private var showsTools = false
    @FocusState private var enteringPIN: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(.largeTitle))
                    .foregroundStyle(.teal)
                    .accessibilityHidden(true)
                Text(L10n.text("解锁 PodsStats")).font(.headline)
                #if !os(watchOS)
                if lock.deviceEnabled {
                    Button {
                        enteringPIN = false
                        Task { await lock.verifyDevice() }
                    } label: {
                        Label(L10n.text("系统身份验证"), systemImage: "person.badge.key")
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .disabled(lock.authenticating)
                }
                #endif
                if lock.hasPIN {
                    TimelineView(.periodic(from: .now, by: 1)) { time in
                        if let retry = lock.retryAt, retry > time.date {
                            Text(L10n.format("%lld 秒后可重试", Int64(ceil(retry.timeIntervalSince(time.date)))))
                                .font(.footnote)
                        } else {
                            AppPINField(title: "四位数字 PIN", value: $pin)
                                .focused($enteringPIN)
                                .onSubmit(unlock)
                            Button(L10n.text("解锁"), action: unlock)
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                                .disabled(!AppLock.isPIN(pin))
                        }
                    }
                    .disabled(lock.authenticating)
                }
                if !lock.ready {
                    Button(L10n.text("重试")) { lock.read() }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                }
                AppLockMessage()
                if lock.ready && lock.scope == .listening {
                    Button {
                        showsTools = true
                    } label: {
                        Label(L10n.text("耳机工具"), systemImage: "headphones")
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
                            Button(L10n.text("关闭")) { showsTools = false }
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
    @EnvironmentObject private var lock: AppLock
    @State private var editingPIN = false
    @State private var pin = ""
    @State private var confirmation = ""

    var body: some View {
        Form {
            #if !os(watchOS)
            Section {
                Toggle(L10n.text("系统身份验证"), isOn: Binding(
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
                    Button(L10n.text("保存 PIN")) {
                        if lock.setPIN(pin) { finishEditing() }
                    }
                    .disabled(!AppLock.isPIN(pin) || pin != confirmation)
                    Button(L10n.text("取消"), role: .cancel, action: finishEditing)
                } else {
                    Button(L10n.text(lock.hasPIN ? "更改 PIN" : "设置 PIN")) { editingPIN = true }
                    if lock.hasPIN {
                        Button(L10n.text("移除 PIN"), role: .destructive) { lock.removePIN() }
                    }
                }
            }
            if lock.enabled {
                Section {
                    Picker(L10n.text("保护范围"), selection: Binding(
                        get: { lock.scope }, set: lock.setScope
                    )) {
                        ForEach(AppLock.Scope.allCases) { scope in
                            Text(L10n.text(scope.rawValue)).tag(scope)
                        }
                    }
                    Picker(L10n.text("后台重新上锁"), selection: Binding(
                        get: { lock.relock }, set: lock.setRelock
                    )) {
                        ForEach(AppLock.Relock.allCases) { relock in
                            Text(relock.title).tag(relock)
                        }
                    }
                    Picker(L10n.text("单次解锁时长"), selection: Binding(
                        get: { lock.sessionSeconds }, set: lock.setSessionSeconds
                    )) {
                        ForEach(AppLock.sessionChoices, id: \.self) { seconds in
                            Text(seconds == 0 ? L10n.text("不限") : AppLock.Relock.duration(seconds)).tag(seconds)
                        }
                    }
                }
                Button(L10n.text("立即锁定")) { lock.lock() }
            }
            AppLockMessage()
        }
        .navigationTitle(L10n.text("应用锁"))
        .onDisappear(perform: finishEditing)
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

    var body: some View {
        SecureField(L10n.text(title), text: $value)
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
    @EnvironmentObject private var lock: AppLock

    var body: some View {
        if let message = lock.message {
            Text(L10n.text(message)).font(.footnote).foregroundStyle(.secondary)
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
