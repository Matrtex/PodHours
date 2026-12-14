// 系统权限一览与一键授权引导页。

import AVFAudio
import SwiftUI
import UIKit

@MainActor
struct PermissionSettingsView: View {
    @Binding var requestingPermissions: Bool
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @StateObject private var permissions = AppPermissions()
    @State private var operation: Operation?

    private enum Operation: Equatable {
        case check
        case request([AppPermission])
    }

    var body: some View {
        Form {
            Section {
                actions
                if let date = permissions.checkedAt {
                    LabeledContent(L10n.text("上次检查")) {
                        Text(date, format: .dateTime.hour().minute().second())
                    }
                    .font(.footnote)
                    .foregroundStyle(ListeningTheme.secondary)
                }
            } footer: {
                Text(L10n.text("系统会逐项询问，你可以分别选择允许或拒绝。"))
            }
            Section {
                row(.listening, symbol: "headphones", tint: ListeningTheme.blue)
                row(.correlation, symbol: "heart.text.square", tint: ListeningTheme.rose)
            } header: {
                Text(L10n.text("Apple 健康"))
            } footer: {
                Text(L10n.text("健康数据的读取选择仅自己可见。请在「设置 → 隐私与安全性 → 健康 → PodsStats」核对。"))
            }
            Section {
                row(.notifications, symbol: "bell", tint: ListeningTheme.amber)
                row(.photos, symbol: "photo", tint: ListeningTheme.mint)
                row(.motion, symbol: "gyroscope", tint: ListeningTheme.blue)
                row(.liveActivities, symbol: "waveform", tint: ListeningTheme.rose)
            }
        }
        .navigationTitle(L10n.text("权限管理"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background {
            ListeningTheme.background.ignoresSafeArea()
            AmbientGlassBackdrop().ignoresSafeArea()
        }
        .listeningBarBackground(for: .navigationBar)
        .onAppear { operation = .check }
        .onDisappear { stopOperation() }
        .onChange(of: scenePhase) { phase in
            if phase == .background { stopOperation() }
            if phase == .active, operation == nil { operation = .check }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)) { _ in
            if scenePhase == .active, operation == nil { operation = .check }
        }
        .task(id: operation) {
            guard let operation else { return }
            switch operation {
            case .check: await permissions.check()
            case .request(let features): await permissions.request(features)
            }
            if !Task.isCancelled { stopOperation() }
        }
    }

    private func request(_ features: [AppPermission]) {
        requestingPermissions = true
        operation = .request(features)
    }

    private func stopOperation() {
        requestingPermissions = false
        operation = nil
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                request(AppPermission.allCases)
            } label: {
                HStack {
                    if operation == .request(AppPermission.allCases) { ProgressView() }
                    Label(L10n.text("一键授权"), systemImage: "hand.raised.fill")
                }
                .frame(maxWidth: .infinity)
            }
            .listeningActionStyle(prominent: true)
            .disabled(!permissions.statuses.values.contains(.pending))
            Button {
                operation = .check
            } label: {
                HStack {
                    if operation == .check { ProgressView() }
                    Label(L10n.text("检查授权"), systemImage: "arrow.clockwise")
                }
                .frame(maxWidth: .infinity)
            }
            .listeningActionStyle()
        }
        .controlSize(.large)
        .disabled(operation != nil)
        .padding(.vertical, 4)
    }

    private func row(_ feature: AppPermission, symbol: String, tint: Color) -> some View {
        let status = permissions.statuses[feature]
        return VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    title(feature, symbol: symbol, tint: tint, status: status)
                    Spacer(minLength: 0)
                    action(for: feature, status: status)
                }
                VStack(alignment: .leading, spacing: 6) {
                    title(feature, symbol: symbol, tint: tint, status: status)
                    action(for: feature, status: status)
                }
            }
            if feature == .correlation {
                Text(L10n.text("步数、运动时间、睡眠、静息心率和心率变异性"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            if let error = permissions.errors[feature] {
                Text(error).font(.footnote).foregroundStyle(ListeningTheme.warning)
            }
        }
        .padding(.vertical, 4)
    }

    private func title(_ feature: AppPermission, symbol: String, tint: Color,
                       status: AppPermission.Status?) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.text(feature.rawValue))
                if let status {
                    Text(L10n.text(status.rawValue))
                        .font(.subheadline)
                        .foregroundStyle(status.tint)
                }
            }
        } icon: {
            Image(systemName: symbol).foregroundStyle(tint)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func action(for feature: AppPermission, status: AppPermission.Status?) -> some View {
        if status == .pending {
            Button {
                request([feature])
            } label: {
                HStack {
                    if operation == .request([feature]) { ProgressView() }
                    Text(L10n.text("申请授权"))
                }
            }
            .accessibilityLabel("\(L10n.text(feature.rawValue)) · \(L10n.text("申请授权"))")
            .listeningActionStyle()
            .disabled(operation != nil)
        } else if status == .denied || status == .limited || status == .allowed {
            Button(L10n.text("打开设置")) {
                let path = feature == .notifications ? UIApplication.openNotificationSettingsURLString
                                                     : UIApplication.openSettingsURLString
                if let url = URL(string: path) { openURL(url) }
            }
            .accessibilityLabel("\(L10n.text(feature.rawValue)) · \(L10n.text("打开设置"))")
            .listeningActionStyle()
            .disabled(operation != nil)
        }
    }
}

private extension AppPermission.Status {
    var tint: Color {
        switch self {
        case .allowed: return ListeningTheme.mint
        case .denied, .restricted, .unknown: return ListeningTheme.warning
        case .pending, .limited, .requested, .unavailable, .disconnected: return ListeningTheme.secondary
        }
    }
}
