// 自定义云端 AI 终结点配置页与多轮对话式聆听分析组件（共享于 iOS / macOS / visionOS）。

import SwiftUI

struct CloudAISettingsView: View {
    @ObservedObject private var store = CloudAISettingsStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var draft: CloudAIConfig
    @State private var keyOriginHost: String
    @State private var testing = false
    @State private var testStatus: String?
    @State private var testSucceeded = false
    @State private var verifiedDraftSignature: String?
    @State private var noticeText: String?
    @State private var showKey = false

    init() {
        let current = CloudAISettingsStore.shared.config
        _draft = State(initialValue: current)
        _keyOriginHost = State(initialValue: CloudAISettingsStore.shared.persistedKeyHost)
    }

    private var hasUnsavedChanges: Bool {
        CloudAIConfig(
            enabled: draft.enabled,
            apiProtocol: draft.apiProtocol,
            baseURL: draft.trimmedBaseURL,
            model: draft.trimmedModel,
            apiKey: draft.trimmedKey
        ) != store.config
    }

    var body: some View {
        Form {
            Section {
                Toggle(L10n.text("启用自定义云端 AI"), isOn: $draft.enabled)
            } footer: {
                Text(L10n.text("开启后，仅在你主动点击云端分析或发起对话时，才将脱敏后的统计汇总，以及你输入的提问和当前服务商的近期对话记录发送到你配置的终结点，绝不上传原始健康明细记录。"))
            }

            Section(L10n.text("快捷服务商预设")) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CloudAIPreset.all) { preset in
                            Button(L10n.text(preset.name)) {
                                applyPresetToDraft(preset)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section(L10n.text("自定义终结点参数")) {
                Picker(L10n.text("接口协议"), selection: $draft.apiProtocol) {
                    ForEach(CloudAIProtocol.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("终结点 URL（Base URL 或完整路径）"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(draft.apiProtocol.endpointPlaceholder, text: $draft.baseURL)
                        .textContentType(.URL)
                        #if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("模型名称"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(draft.apiProtocol.modelPlaceholder, text: $draft.model)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled()
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(L10n.text("API Key（存本机钥匙串，本地网关可留空）"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.text(showKey ? "隐藏" : "显示")) { showKey.toggle() }
                            .font(.caption)
                            .buttonStyle(.borderless)
                    }
                    if showKey {
                        TextField("sk-...", text: $draft.apiKey)
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .autocorrectionDisabled()
                    } else {
                        SecureField("sk-...", text: $draft.apiKey)
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .autocorrectionDisabled()
                    }
                    if let noticeText {
                        Label(noticeText, systemImage: "info.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if store.keychainSaveFailed {
                        Label(L10n.text("钥匙串写入失败，未保存终结点变更"), systemImage: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Section {
                Button {
                    saveDraft()
                } label: {
                    Label(L10n.text(hasUnsavedChanges ? "保存终结点配置" : "配置已保存"), systemImage: "checkmark.shield")
                }
                .disabled(!hasUnsavedChanges)

                Button {
                    Task { await runTest() }
                } label: {
                    HStack {
                        if testing {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "bolt.horizontal.circle")
                        }
                        Text(L10n.text(testing ? "正在测试连通性…" : "测试终结点连接"))
                    }
                }
                .disabled(testing || draft.trimmedBaseURL.isEmpty || draft.trimmedModel.isEmpty)

                if let testStatus {
                    Label(testStatus, systemImage: testSucceeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(testSucceeded ? .green : .orange)
                }
            }

            Section {
                Button(L10n.text("清除终结点与密钥"), role: .destructive) {
                    if store.clearAll() {
                        draft = store.config
                        keyOriginHost = ""
                        verifiedDraftSignature = nil
                        testStatus = nil
                        noticeText = L10n.text("已清除云端终结点配置与密钥。")
                    }
                }
            }
        }
        .navigationTitle(L10n.text("自定义云端 AI"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onChange(of: draft.baseURL) { _ in
            handleEndpointChange()
        }
        .onChange(of: draft.apiKey) { _ in
            if !draft.trimmedKey.isEmpty {
                keyOriginHost = draft.endpointHost
            } else {
                keyOriginHost = ""
            }
            if verifiedDraftSignature != draft.connectionSignature {
                verifiedDraftSignature = nil
            }
        }
        .onChange(of: draft.apiProtocol) { _ in
            if verifiedDraftSignature != draft.connectionSignature { verifiedDraftSignature = nil }
        }
        .onChange(of: draft.model) { _ in
            if verifiedDraftSignature != draft.connectionSignature { verifiedDraftSignature = nil }
        }
    }

    private func handleEndpointChange() {
        let newHost = draft.endpointHost
        if verifiedDraftSignature != draft.connectionSignature {
            verifiedDraftSignature = nil
        }
        // 手动修改 URL 到不同主机时自动清空原有 API Key，防止旧密钥发送至新终结点。
        if !draft.trimmedKey.isEmpty, !keyOriginHost.isEmpty, !newHost.isEmpty, newHost != keyOriginHost {
            draft.apiKey = ""
            keyOriginHost = ""
            testStatus = nil
            noticeText = L10n.text("检测到终结点主机变更，已自动清空原 API Key，请重新填写并保存。")
        }
    }

    private func applyPresetToDraft(_ preset: CloudAIPreset) {
        let newHost = URL(string: preset.baseURL)?.host?.lowercased() ?? ""
        let oldHost = keyOriginHost.isEmpty ? draft.endpointHost : keyOriginHost
        let keepKey = !draft.trimmedKey.isEmpty && !oldHost.isEmpty && oldHost == newHost
        draft = CloudAIConfig(
            enabled: keepKey ? draft.enabled : false,
            apiProtocol: preset.apiProtocol,
            baseURL: preset.baseURL,
            model: preset.defaultModel,
            apiKey: keepKey ? draft.apiKey : ""
        )
        keyOriginHost = keepKey ? newHost : ""
        verifiedDraftSignature = nil
        testStatus = nil
        noticeText = keepKey
            ? L10n.format("已切换至 %@ 预设，点击保存后生效。", L10n.text(preset.name))
            : L10n.format("已填入 %@ 预设并清空原 API Key，请填入新密钥并点击保存。", L10n.text(preset.name))
    }

    private func saveDraft() {
        let sig = verifiedDraftSignature
        if store.save(draft, verifiedSignature: sig) {
            draft = store.config
            keyOriginHost = store.persistedKeyHost
            noticeText = L10n.text("终结点配置已保存。")
        }
    }

    @MainActor
    private func runTest() async {
        testing = true
        testStatus = nil
        defer { testing = false }
        var probeConfig = draft
        probeConfig.enabled = true
        let probeSignature = probeConfig.connectionSignature
        do {
            let reply = try await CloudAIClient.testConnection(config: probeConfig)
            guard draft.trimmedBaseURL == probeConfig.trimmedBaseURL,
                  draft.trimmedModel == probeConfig.trimmedModel,
                  draft.trimmedKey == probeConfig.trimmedKey,
                  draft.apiProtocol == probeConfig.apiProtocol else { return }
            testSucceeded = true
            verifiedDraftSignature = probeSignature
            store.markVerified(for: probeConfig)
            testStatus = L10n.format("连接成功 · %@ · 耗时 %lld ms", reply.model, Int64(reply.elapsedMs))
        } catch {
            testSucceeded = false
            testStatus = error.localizedDescription
        }
    }
}

/// 聆听分析页内嵌的多轮对话式分析交互区块（优先使用云端自定义 AI，亦可无缝切至本机 AI 问答）。
struct ListeningChatSection: View {
    let aggregates: String
    let canUseAppleAI: Bool
    let hasOfflineQwen: Bool
    let onOpenCloudSettings: () -> Void

    @ObservedObject private var cloudStore = CloudAISettingsStore.shared
    // 严格隔离本机对话与不同云端服务商的对话历史，防止跨服务商或本机隐私上下文外泄。
    @State private var cloudMessagesByScope: [String: [CloudAIChatMessage]] = [:]
    @State private var localMessages: [CloudAIChatMessage] = []
    @State private var draft = ""
    @State private var sending = false
    @State private var errorText: String?
    // 显式记录用户手动选择的对话模式：一旦锁定本机离线 AI，即使本机引擎失效也绝不自动切回云端。
    @State private var pinnedEngine: PinnedEngine?
    @State private var currentTask: Task<Void, Never>?

    private enum PinnedEngine: Hashable {
        case cloud, local
    }

    private var hasLocalEngine: Bool { canUseAppleAI || hasOfflineQwen }

    private var activeCloudScope: String { cloudStore.config.providerScopeKey }

    private var activeMessages: [CloudAIChatMessage] {
        activeUsesCloud ? (cloudMessagesByScope[activeCloudScope] ?? []) : localMessages
    }

    private var quickQuestions: [String] {
        [
            L10n.text("我的听力负荷安全吗？"),
            L10n.text("如何优化我的每日佩戴习惯？"),
            L10n.text("相比上个周期有什么明显变化？"),
            L10n.text("给我一份可执行的护耳计划")
        ]
    }

    private var activeUsesCloud: Bool {
        switch pinnedEngine {
        case .local:
            return false
        case .cloud:
            return cloudStore.config.isReady
        case nil:
            return cloudStore.config.isReady
        }
    }

    private var isLocalPinnedUnavailable: Bool {
        pinnedEngine == .local && !hasLocalEngine
    }

    private var canSendWithActiveEngine: Bool {
        activeUsesCloud ? cloudStore.config.isReady : hasLocalEngine
    }

    private var hasAnyEngine: Bool {
        cloudStore.config.isReady || hasLocalEngine
    }

    private var enginePickerBinding: Binding<Bool> {
        Binding(
            get: { activeUsesCloud },
            set: { chooseCloud in
                pinnedEngine = chooseCloud ? .cloud : .local
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label(L10n.text("对话式分析"), systemImage: "bubble.left.and.bubble.right.fill")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if !activeMessages.isEmpty {
                    Button(L10n.text("清空")) {
                        currentTask?.cancel()
                        sending = false
                        if activeUsesCloud {
                            cloudMessagesByScope[activeCloudScope] = []
                        } else {
                            localMessages.removeAll()
                        }
                        errorText = nil
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
                Button {
                    onOpenCloudSettings()
                } label: {
                    Label(L10n.text(cloudStore.config.isReady ? "终结点" : "配置云端 AI"), systemImage: "slider.horizontal.3")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .buttonBorderShape(.capsule)
            }

            if cloudStore.config.isReady && (hasLocalEngine || pinnedEngine == .local) {
                Picker(L10n.text("对话引擎"), selection: enginePickerBinding) {
                    Text(L10n.format("云端 · %@", cloudStore.config.trimmedModel)).tag(true)
                    Text(L10n.text("本机离线 AI")).tag(false)
                }
                .pickerStyle(.segmented)
            }

            Text(activeUsesCloud
                 ? L10n.format("当前由自定义终结点（%@）驱动多轮问答，发送内容包含脱敏统计摘要、你的提问与当前服务商的近期对话历史。", cloudStore.config.trimmedModel)
                 : (isLocalPinnedUnavailable
                    ? L10n.text("本机离线 AI 当前不可用，已暂停发送以保护隐私；如需改用云端分析请手动切换。")
                    : L10n.text("支持围绕当前聆听报告连续提问。配置自定义云端 AI 终结点后可解锁完整大模型深度对话。")))
                .font(.caption)
                .foregroundStyle(isLocalPinnedUnavailable ? .orange : .secondary)

            // 快捷提问胶囊
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickQuestions, id: \.self) { prompt in
                        Button(prompt) {
                            send(question: prompt)
                        }
                        .font(.caption)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .buttonBorderShape(.capsule)
                        .disabled(sending || !canSendWithActiveEngine)
                    }
                }
                .padding(.vertical, 2)
            }

            if !activeMessages.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(activeMessages) { message in
                        messageBubble(message)
                    }
                }
            }

            if sending {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(L10n.text("正在思考回答…"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(L10n.text("停止"), role: .cancel) {
                        currentTask?.cancel()
                        sending = false
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            if hasAnyEngine {
                HStack(spacing: 8) {
                    TextField(L10n.text("针对这份聆听报告继续提问…"), text: $draft, axis: .vertical)
                        .lineLimit(1...3)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { send(question: draft) }
                    Button {
                        send(question: draft)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                    }
                    .disabled(sending || !canSendWithActiveEngine || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel(L10n.text("发送问题"))
                }
            } else {
                Button {
                    onOpenCloudSettings()
                } label: {
                    Label(L10n.text("配置自定义云端 AI 终结点开启对话分析"), systemImage: "network")
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
            }
        }
        .onDisappear { currentTask?.cancel() }
        .onChange(of: activeUsesCloud) { nowCloud in
            currentTask?.cancel()
            sending = false
            errorText = nil
            // 切向云端时清空未发送草稿，避免先前为本机输入的内容误发至云端。
            if nowCloud { draft = "" }
        }
        .onChange(of: activeCloudScope) { _ in
            currentTask?.cancel()
            sending = false
            errorText = nil
        }
    }

    private func messageBubble(_ message: CloudAIChatMessage) -> some View {
        let isUser = message.role == .user
        return HStack {
            if isUser { Spacer(minLength: 28) }
            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                if let label = message.providerLabel, !isUser {
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(verbatim: message.content)
                    .font(.subheadline)
                    .textSelection(.enabled)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        isUser ? Color.accentColor.opacity(0.20) : Color.primary.opacity(0.07),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
            }
            if !isUser { Spacer(minLength: 20) }
        }
    }

    private func send(question raw: String) {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, !sending, canSendWithActiveEngine else { return }
        draft = ""
        errorText = nil
        let useCloud = activeUsesCloud
        let cloudConfig = cloudStore.config
        let scopeKey = cloudConfig.providerScopeKey
        let userMessage = CloudAIChatMessage(role: .user, content: cleaned)
        if useCloud {
            cloudMessagesByScope[scopeKey, default: []].append(userMessage)
        } else {
            localMessages.append(userMessage)
        }
        sending = true

        // 云端请求仅携带当前服务商的独立会话历史，不混入其他服务商或本机对话记录。
        let snapshotHistory = useCloud ? (cloudMessagesByScope[scopeKey] ?? []) : localMessages
        let locale = L10n.locale

        currentTask?.cancel()
        currentTask = Task {
            defer {
                if !Task.isCancelled { sending = false }
            }
            do {
                let answer: String
                let providerLabel: String
                if useCloud {
                    let reply = try await CloudAIClient.chat(
                        config: cloudConfig,
                        aggregates: aggregates,
                        history: snapshotHistory,
                        locale: locale
                    )
                    cloudStore.markVerified(for: cloudConfig)
                    answer = reply.text
                    providerLabel = "\(cloudConfig.apiProtocol.title) · \(reply.model) · \(reply.elapsedMs) ms"
                } else if canUseAppleAI {
                    let combinedPrompt = Self.composeLocalPrompt(aggregates: aggregates, history: snapshotHistory)
                    answer = try await ListeningAnalysisModel.chat(combinedPrompt, locale: locale)
                    providerLabel = "Apple Intelligence"
                } else {
                    let combinedPrompt = Self.composeLocalPrompt(aggregates: aggregates, history: snapshotHistory)
                    answer = try await ListeningOfflineModel.shared.generate(combinedPrompt, locale: locale)
                    providerLabel = "Qwen2.5-0.5B-Instruct"
                }
                guard !Task.isCancelled else { return }
                let replyMessage = CloudAIChatMessage(role: .assistant, content: answer, providerLabel: providerLabel)
                if useCloud {
                    cloudMessagesByScope[scopeKey, default: []].append(replyMessage)
                } else {
                    localMessages.append(replyMessage)
                }
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                errorText = error.localizedDescription
            }
        }
    }

    /// 按 UTF-8 字节预算裁剪多轮历史，避免本地 Qwen 离线模型超出上下文长度而直接失败。
    private static func composeLocalPrompt(aggregates: String, history: [CloudAIChatMessage]) -> String {
        let header = "Summary stats:\n\(truncateUTF8(aggregates, maxBytes: 900))\n\nConversation:\n"
        let footer = "\n\nAnswer the user's latest question concisely."
        let maxConversationBytes = 1800
        var selectedLines: [String] = []
        var usedBytes = 0
        for (idx, msg) in history.suffix(6).reversed().enumerated() {
            let role = msg.role == .user ? "User" : "Assistant"
            let maxTurnBytes = idx == 0 ? 900 : 420
            let line = "\(role): \(truncateUTF8(msg.content, maxBytes: maxTurnBytes))"
            let lineBytes = line.utf8.count + (selectedLines.isEmpty ? 0 : 1)
            if !selectedLines.isEmpty && usedBytes + lineBytes > maxConversationBytes { break }
            selectedLines.append(line)
            usedBytes += lineBytes
        }
        let turns = selectedLines.reversed().joined(separator: "\n")
        return "\(header)\(turns)\(footer)"
    }

    private static func truncateUTF8(_ text: String, maxBytes: Int) -> String {
        guard text.utf8.count > maxBytes, maxBytes > 12 else { return text }
        var end = text.startIndex
        var count = 0
        for idx in text.indices {
            let next = text.index(after: idx)
            let charBytes = text[idx..<next].utf8.count
            if count + charBytes > maxBytes - 3 { break }
            count += charBytes
            end = next
        }
        return String(text[..<end]) + "…"
    }
}
