// 自定义云端 AI 终结点配置、Keychain 安全密钥存储与 6 协议多轮对话分析客户端（兼容 iOS/macOS/visionOS）。

import CryptoKit
import Foundation
import Security

enum CloudAIProtocol: String, CaseIterable, Identifiable, Codable {
    case openAICompatible = "openai"
    case openAIResponses = "openai_responses"
    case anthropic = "anthropic"
    case gemini = "gemini"
    case azureOpenAI = "azure_openai"
    case ollama = "ollama"

    var id: Self { self }

    var title: String {
        switch self {
        case .openAICompatible: return L10n.text("OpenAI Chat 兼容")
        case .openAIResponses: return "OpenAI Responses API"
        case .anthropic: return "Anthropic (Claude)"
        case .gemini: return "Google Gemini"
        case .azureOpenAI: return "Azure OpenAI"
        case .ollama: return L10n.text("Ollama 原生 (/api/chat)")
        }
    }

    var endpointPlaceholder: String {
        switch self {
        case .openAICompatible: return "https://api.openai.com/v1"
        case .openAIResponses: return "https://api.openai.com/v1/responses"
        case .anthropic: return "https://api.anthropic.com/v1"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        case .azureOpenAI: return "https://{resource}.openai.azure.com/openai/deployments/{deployment}/chat/completions?api-version=2024-10-21"
        case .ollama: return "http://127.0.0.1:11434"
        }
    }

    var modelPlaceholder: String {
        switch self {
        case .openAICompatible: return "gpt-4o-mini"
        case .openAIResponses: return "gpt-4.1-mini"
        case .anthropic: return "claude-3-7-sonnet-latest"
        case .gemini: return "gemini-2.5-flash"
        case .azureOpenAI: return "gpt-4o-mini"
        case .ollama: return "qwen2.5:7b"
        }
    }
}

struct CloudAIPreset: Identifiable {
    let id: String
    let name: String
    let apiProtocol: CloudAIProtocol
    let baseURL: String
    let defaultModel: String

    static let all: [CloudAIPreset] = [
        CloudAIPreset(id: "openai", name: "OpenAI (Chat)", apiProtocol: .openAICompatible,
                      baseURL: "https://api.openai.com/v1", defaultModel: "gpt-4o-mini"),
        CloudAIPreset(id: "openai_resp", name: "OpenAI (Responses)", apiProtocol: .openAIResponses,
                      baseURL: "https://api.openai.com/v1", defaultModel: "gpt-4.1-mini"),
        CloudAIPreset(id: "anthropic", name: "Claude (Anthropic)", apiProtocol: .anthropic,
                      baseURL: "https://api.anthropic.com/v1", defaultModel: "claude-3-7-sonnet-latest"),
        CloudAIPreset(id: "gemini", name: "Google Gemini", apiProtocol: .gemini,
                      baseURL: "https://generativelanguage.googleapis.com/v1beta", defaultModel: "gemini-2.5-flash"),
        CloudAIPreset(id: "deepseek", name: "DeepSeek", apiProtocol: .openAICompatible,
                      baseURL: "https://api.deepseek.com/v1", defaultModel: "deepseek-chat"),
        CloudAIPreset(id: "openrouter", name: "OpenRouter", apiProtocol: .openAICompatible,
                      baseURL: "https://openrouter.ai/api/v1", defaultModel: "openai/gpt-4o-mini"),
        CloudAIPreset(id: "xai", name: "xAI (Grok)", apiProtocol: .openAICompatible,
                      baseURL: "https://api.x.ai/v1", defaultModel: "grok-3-mini"),
        CloudAIPreset(id: "groq", name: "Groq", apiProtocol: .openAICompatible,
                      baseURL: "https://api.groq.com/openai/v1", defaultModel: "llama-3.3-70b-versatile"),
        CloudAIPreset(id: "mistral", name: "Mistral", apiProtocol: .openAICompatible,
                      baseURL: "https://api.mistral.ai/v1", defaultModel: "mistral-small-latest"),
        CloudAIPreset(id: "azure", name: "Azure OpenAI", apiProtocol: .azureOpenAI,
                      baseURL: "https://YOUR-RESOURCE.openai.azure.com/openai/deployments/gpt-4o-mini/chat/completions?api-version=2024-10-21",
                      defaultModel: "gpt-4o-mini"),
        CloudAIPreset(id: "dashscope", name: "通义千问", apiProtocol: .openAICompatible,
                      baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1", defaultModel: "qwen-plus"),
        CloudAIPreset(id: "moonshot", name: "Kimi (Moonshot)", apiProtocol: .openAICompatible,
                      baseURL: "https://api.moonshot.cn/v1", defaultModel: "moonshot-v1-8k"),
        CloudAIPreset(id: "zhipu", name: "智谱 GLM", apiProtocol: .openAICompatible,
                      baseURL: "https://open.bigmodel.cn/api/paas/v4", defaultModel: "glm-4-flash"),
        CloudAIPreset(id: "siliconflow", name: "硅基流动", apiProtocol: .openAICompatible,
                      baseURL: "https://api.siliconflow.cn/v1", defaultModel: "Qwen/Qwen2.5-7B-Instruct"),
        CloudAIPreset(id: "doubao", name: "火山方舟 · 豆包", apiProtocol: .openAICompatible,
                      baseURL: "https://ark.cn-beijing.volces.com/api/v3", defaultModel: "doubao-1-5-pro-32k-250115"),
        CloudAIPreset(id: "hunyuan", name: "腾讯混元", apiProtocol: .openAICompatible,
                      baseURL: "https://api.hunyuan.cloud.tencent.com/v1", defaultModel: "hunyuan-turbo"),
        CloudAIPreset(id: "ollama", name: "Ollama (本机原生)", apiProtocol: .ollama,
                      baseURL: "http://127.0.0.1:11434", defaultModel: "qwen2.5:7b"),
        CloudAIPreset(id: "lmstudio", name: "LM Studio (本机)", apiProtocol: .openAICompatible,
                      baseURL: "http://127.0.0.1:1234/v1", defaultModel: "local-model")
    ]
}

struct CloudAIChatMessage: Identifiable, Equatable, Sendable {
    enum Role: String, Sendable {
        case user, assistant
    }

    let id: UUID
    let role: Role
    var content: String
    let providerLabel: String?

    init(id: UUID = UUID(), role: Role, content: String, providerLabel: String? = nil) {
        self.id = id
        self.role = role
        self.content = content
        self.providerLabel = providerLabel
    }
}

struct CloudAIConfig: Equatable, Sendable {
    var enabled: Bool
    var apiProtocol: CloudAIProtocol
    var baseURL: String
    var model: String
    var apiKey: String

    var isReady: Bool {
        enabled && !trimmedBaseURL.isEmpty && !trimmedModel.isEmpty && isValidEndpointURL
    }

    var trimmedBaseURL: String { baseURL.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedModel: String { model.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedKey: String { apiKey.trimmingCharacters(in: .whitespacesAndNewlines) }
    var endpointHost: String { URL(string: trimmedBaseURL)?.host?.lowercased() ?? "" }
    var apiKeyFingerprint: String {
        guard !trimmedKey.isEmpty else { return "nokey" }
        let digest = SHA256.hash(data: Data(trimmedKey.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }
    var providerScopeKey: String {
        "\(apiProtocol.rawValue)|\(endpointHost)|\(trimmedBaseURL.lowercased())|\(trimmedModel.lowercased())|\(apiKeyFingerprint)"
    }
    var connectionSignature: String { "\(apiProtocol.rawValue)|\(trimmedBaseURL)|\(trimmedModel)|\(trimmedKey)" }

    /// 仅允许 https，以及用于本地 Ollama/LM Studio/局域网网关的 http 地址。
    var isValidEndpointURL: Bool {
        guard let url = URL(string: trimmedBaseURL),
              let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased(), !host.isEmpty else {
            return false
        }
        if scheme == "https" { return true }
        if scheme == "http" {
            return host == "localhost" || host == "127.0.0.1" || host == "::1"
                || host.hasPrefix("192.168.") || host.hasPrefix("10.") || host.hasSuffix(".local")
        }
        return false
    }
}

/// API Key 仅存储在系统 Keychain 中，不随普通偏好或 JSON 设置备份导出。
private enum CloudAIKeychain {
    private static let service = "com.erdong97.podsstats.cloudai"
    private static let account = "customEndpointApiKey"

    static func load() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return ""
        }
        return value
    }

    @discardableResult
    static func save(_ value: String) -> Bool {
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            let status = SecItemDelete(baseQuery as CFDictionary)
            return status == errSecSuccess || status == errSecItemNotFound
        }
        guard let data = trimmed.data(using: .utf8) else { return false }
        // 优先原地原子更新，避免先删除后写入失败时导致原有密钥永久丢失。
        let updateAttributes: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, updateAttributes as CFDictionary)
        if updateStatus == errSecSuccess { return true }
        guard updateStatus == errSecItemNotFound else { return false }
        var insert = baseQuery
        insert[kSecValueData as String] = data
        insert[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(insert as CFDictionary, nil) == errSecSuccess
    }
}

@MainActor
final class CloudAISettingsStore: ObservableObject {
    static let shared = CloudAISettingsStore()

    @Published private(set) var config: CloudAIConfig
    @Published private(set) var keychainSaveFailed = false
    @Published private(set) var verifiedConfigSignature: String?

    private var lastPersistedKey: String
    private(set) var persistedKeyHost: String

    var isConnectionVerified: Bool {
        config.isReady && verifiedConfigSignature == config.connectionSignature
    }

    private enum Keys {
        static let enabled = "cloudAI.enabled.v1"
        static let apiProtocol = "cloudAI.protocol.v1"
        static let baseURL = "cloudAI.baseURL.v1"
        static let model = "cloudAI.model.v1"
        static let apiKeyHost = "cloudAI.apiKeyHost.v1"
    }

    private init() {
        let d = UserDefaults.standard
        let proto = CloudAIProtocol(rawValue: d.string(forKey: Keys.apiProtocol) ?? "") ?? .openAICompatible
        let savedBaseURL = (d.string(forKey: Keys.baseURL) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let savedHost = URL(string: savedBaseURL)?.host?.lowercased() ?? ""
        let rawKeyHost = (d.string(forKey: Keys.apiKeyHost) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var loadedKey = CloudAIKeychain.load().trimmingCharacters(in: .whitespacesAndNewlines)

        // 若历史上因异常写入导致钥匙串绑定主机与当前终结点主机不匹配，启动时保护性丢弃旧密钥。
        if !loadedKey.isEmpty, !rawKeyHost.isEmpty, !savedHost.isEmpty, rawKeyHost != savedHost {
            loadedKey = ""
            if CloudAIKeychain.save("") {
                d.removeObject(forKey: Keys.apiKeyHost)
            }
        } else if !loadedKey.isEmpty && rawKeyHost.isEmpty && !savedHost.isEmpty {
            d.set(savedHost, forKey: Keys.apiKeyHost)
        }

        lastPersistedKey = loadedKey
        persistedKeyHost = loadedKey.isEmpty ? "" : (rawKeyHost.isEmpty ? savedHost : rawKeyHost)
        config = CloudAIConfig(
            enabled: d.bool(forKey: Keys.enabled),
            apiProtocol: proto,
            baseURL: savedBaseURL,
            model: (d.string(forKey: Keys.model) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: loadedKey
        )
    }

    /// 原子保存配置：先校验主机隔离并完成 Keychain 写入/删除，成功后再落盘 UserDefaults，避免新地址与旧密钥错配。
    @discardableResult
    func save(_ candidate: CloudAIConfig, verifiedSignature: String? = nil) -> Bool {
        var sanitized = CloudAIConfig(
            enabled: candidate.enabled,
            apiProtocol: candidate.apiProtocol,
            baseURL: candidate.trimmedBaseURL,
            model: candidate.trimmedModel,
            apiKey: candidate.trimmedKey
        )
        let nextHost = sanitized.endpointHost
        // 未更换密钥却更换了终结点主机时，强制清空旧密钥防止凭据外泄至第三方主机。
        if !sanitized.apiKey.isEmpty,
           sanitized.apiKey == lastPersistedKey,
           !persistedKeyHost.isEmpty,
           nextHost != persistedKeyHost {
            sanitized.apiKey = ""
        }

        let nextKey = sanitized.apiKey
        if nextKey != lastPersistedKey {
            guard CloudAIKeychain.save(nextKey) else {
                keychainSaveFailed = true
                return false
            }
            lastPersistedKey = nextKey
        }

        let boundHost = nextKey.isEmpty ? "" : nextHost
        persistedKeyHost = boundHost
        keychainSaveFailed = false

        let d = UserDefaults.standard
        d.set(sanitized.enabled, forKey: Keys.enabled)
        d.set(sanitized.apiProtocol.rawValue, forKey: Keys.apiProtocol)
        d.set(sanitized.baseURL, forKey: Keys.baseURL)
        d.set(sanitized.model, forKey: Keys.model)
        if boundHost.isEmpty {
            d.removeObject(forKey: Keys.apiKeyHost)
        } else {
            d.set(boundHost, forKey: Keys.apiKeyHost)
        }

        config = sanitized
        if let verifiedSignature, verifiedSignature == sanitized.connectionSignature {
            verifiedConfigSignature = verifiedSignature
        } else if verifiedConfigSignature != sanitized.connectionSignature {
            verifiedConfigSignature = nil
        }
        return true
    }

    func markVerified(for verifiedConfig: CloudAIConfig) {
        if verifiedConfig.connectionSignature == config.connectionSignature {
            verifiedConfigSignature = config.connectionSignature
        }
    }

    @discardableResult
    func clearAll() -> Bool {
        save(CloudAIConfig(enabled: false, apiProtocol: .openAICompatible, baseURL: "", model: "", apiKey: ""))
    }
}

enum CloudAIClientError: LocalizedError {
    case invalidEndpoint
    case missingModel
    case httpStatus(Int, String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return L10n.text("请输入有效的 HTTPS 终结点地址（或本机 http://127.0.0.1 地址）。")
        case .missingModel:
            return L10n.text("请先填写云端 AI 模型名称。")
        case .httpStatus(let code, let snippet):
            return snippet.isEmpty
                ? L10n.format("云端接口返回 HTTP %lld", Int64(code))
                : L10n.format("云端接口返回 HTTP %lld：%@", Int64(code), snippet)
        case .emptyResponse:
            return L10n.text("云端 AI 返回了空内容，请检查模型名称与接口协议。")
        }
    }
}

enum CloudAIClient {
    struct Reply: Sendable {
        let text: String
        let elapsedMs: Int
        let model: String
    }

    static func testConnection(config: CloudAIConfig) async throws -> Reply {
        let messages = [CloudAIChatMessage(role: .user, content: "ping")]
        return try await send(config: config, systemPrompt: "Reply with only OK.", messages: messages, maxTokens: 24)
    }

    static func generateInsight(config: CloudAIConfig, aggregates: String, locale: Locale) async throws -> Reply {
        let lang = locale.identifier.replacingOccurrences(of: "_", with: "-").lowercased()
        let system: String
        if lang.hasPrefix("zh") {
            let variant = lang.contains("hant") ? "繁體中文" : "简体中文"
            system = "你是 PodHours 耳机聆听与护耳分析助手。请严格根据下方脱敏后的统计摘要，用\(variant)输出 3–4 条结构清晰、有温度且可执行的深度洞察（聆听节律、护耳音量评估、改进建议）。不要编造未提供的数据，非医疗诊断。"
        } else {
            let name = Locale(identifier: "en_US").localizedString(forIdentifier: locale.identifier) ?? locale.identifier
            system = "You are PodHours listening & hearing-care analyst. Based strictly on the anonymized summary stats below, write 3-4 concise actionable insights in \(name) covering habits, volume safety, and practical tips. Never invent numbers; non-medical guidance."
        }
        return try await send(config: config, systemPrompt: system,
                              messages: [CloudAIChatMessage(role: .user, content: aggregates)], maxTokens: 700)
    }

    static func chat(config: CloudAIConfig, aggregates: String, history: [CloudAIChatMessage], locale: Locale) async throws -> Reply {
        let lang = locale.identifier.replacingOccurrences(of: "_", with: "-").lowercased()
        let system: String
        if lang.hasPrefix("zh") {
            let variant = lang.contains("hant") ? "繁體中文" : "简体中文"
            system = """
            你是 PodHours 对话式聆听分析顾问。以下是用户当前聆听报告的脱敏聚合统计（无原始健康明细）：
            \(aggregates)

            请严格基于以上统计事实用\(variant)回答用户问题，给出清晰、实用、温和的护耳和习惯建议；若问题超出统计数据范围请坦诚说明，非医疗诊断。
            """
        } else {
            let name = Locale(identifier: "en_US").localizedString(forIdentifier: locale.identifier) ?? locale.identifier
            system = """
            You are PodHours conversational listening analyst. Below are anonymized summary statistics for the user's current listening report:
            \(aggregates)

            Answer the user's questions in \(name) strictly based on these metrics. Be clear, practical, and honest if something is not in the data. Non-medical guidance.
            """
        }
        return try await send(config: config, systemPrompt: system, messages: Array(history.suffix(12)), maxTokens: 900)
    }

    static func send(config: CloudAIConfig, systemPrompt: String, messages: [CloudAIChatMessage],
                     maxTokens: Int) async throws -> Reply {
        guard config.isValidEndpointURL else { throw CloudAIClientError.invalidEndpoint }
        let model = config.trimmedModel
        guard !model.isEmpty else { throw CloudAIClientError.missingModel }

        let request = try buildRequest(config: config, model: model, systemPrompt: systemPrompt,
                                       messages: messages, maxTokens: maxTokens)
        let started = Date()
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.timeoutIntervalForRequest = 45
        sessionConfig.timeoutIntervalForResource = 90
        let session = URLSession(configuration: sessionConfig)
        let (data, response) = try await session.data(for: request)
        let elapsedMs = max(1, Int(Date().timeIntervalSince(started) * 1000))

        guard let http = response as? HTTPURLResponse else { throw CloudAIClientError.emptyResponse }
        guard (200...299).contains(http.statusCode) else {
            throw CloudAIClientError.httpStatus(http.statusCode, extractErrorMessage(from: data))
        }
        let text = try parseText(from: data, protocol: config.apiProtocol).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw CloudAIClientError.emptyResponse }
        return Reply(text: text, elapsedMs: elapsedMs, model: model)
    }

    private static func buildRequest(config: CloudAIConfig, model: String, systemPrompt: String,
                                     messages: [CloudAIChatMessage], maxTokens: Int) throws -> URLRequest {
        let base = config.trimmedBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let apiKey = config.trimmedKey
        var payload: [String: Any]
        var request: URLRequest

        switch config.apiProtocol {
        case .openAICompatible:
            let full = base.hasSuffix("/chat/completions") ? base : "\(base)/chat/completions"
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            var apiMessages: [[String: String]] = [["role": "system", "content": systemPrompt]]
            apiMessages.append(contentsOf: messages.map { ["role": $0.role.rawValue, "content": $0.content] })
            payload = ["model": model, "messages": apiMessages, "temperature": 0.4, "max_tokens": maxTokens]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization") }

        case .openAIResponses:
            let full = base.hasSuffix("/responses") ? base : "\(base)/responses"
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            let inputItems: [[String: Any]] = messages.map { msg in
                ["role": msg.role.rawValue, "content": msg.content]
            }
            payload = ["model": model, "instructions": systemPrompt, "input": inputItems,
                       "temperature": 0.4, "max_output_tokens": maxTokens]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization") }

        case .anthropic:
            let full = base.hasSuffix("/messages") ? base : "\(base)/messages"
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            let apiMessages = messages.map { ["role": $0.role.rawValue, "content": $0.content] }
            payload = ["model": model, "system": systemPrompt, "messages": apiMessages,
                       "max_tokens": maxTokens, "temperature": 0.4]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue(apiKey, forHTTPHeaderField: "x-api-key") }
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        case .gemini:
            let encodedModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
            let full = base.contains(":generateContent") ? base : "\(base)/models/\(encodedModel):generateContent"
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            let contents: [[String: Any]] = messages.map { msg in
                ["role": msg.role == .user ? "user" : "model", "parts": [["text": msg.content]]]
            }
            payload = [
                "systemInstruction": ["parts": [["text": systemPrompt]]],
                "contents": contents,
                "generationConfig": ["temperature": 0.4, "maxOutputTokens": maxTokens]
            ]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key") }

        case .azureOpenAI:
            let encodedDeployment = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
            let full: String
            if base.contains("/chat/completions") {
                full = base
            } else {
                full = "\(base)/openai/deployments/\(encodedDeployment)/chat/completions?api-version=2024-10-21"
            }
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            var apiMessages: [[String: String]] = [["role": "system", "content": systemPrompt]]
            apiMessages.append(contentsOf: messages.map { ["role": $0.role.rawValue, "content": $0.content] })
            payload = ["messages": apiMessages, "temperature": 0.4, "max_tokens": maxTokens]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue(apiKey, forHTTPHeaderField: "api-key") }

        case .ollama:
            let full = base.hasSuffix("/api/chat") ? base : "\(base)/api/chat"
            guard let url = URL(string: full) else { throw CloudAIClientError.invalidEndpoint }
            var apiMessages: [[String: String]] = [["role": "system", "content": systemPrompt]]
            apiMessages.append(contentsOf: messages.map { ["role": $0.role.rawValue, "content": $0.content] })
            payload = ["model": model, "messages": apiMessages, "stream": false,
                       "options": ["temperature": 0.4, "num_predict": maxTokens]]
            request = URLRequest(url: url)
            if !apiKey.isEmpty { request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization") }
        }

        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    private static func parseText(from data: Data, protocol apiProtocol: CloudAIProtocol) throws -> String {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CloudAIClientError.emptyResponse
        }
        switch apiProtocol {
        case .openAICompatible, .azureOpenAI:
            if let choices = root["choices"] as? [[String: Any]], let first = choices.first {
                if let msg = first["message"] as? [String: Any] {
                    if let text = msg["content"] as? String { return text }
                    if let parts = msg["content"] as? [[String: Any]] {
                        return parts.compactMap { $0["text"] as? String }.joined()
                    }
                }
                if let text = first["text"] as? String { return text }
            }
        case .openAIResponses:
            if let text = root["output_text"] as? String, !text.isEmpty { return text }
            if let outputs = root["output"] as? [[String: Any]] {
                let parts = outputs.flatMap { ($0["content"] as? [[String: Any]]) ?? [] }
                    .compactMap { $0["text"] as? String }
                if !parts.isEmpty { return parts.joined(separator: "\n") }
            }
        case .anthropic:
            if let blocks = root["content"] as? [[String: Any]] {
                return blocks.compactMap { $0["text"] as? String }.joined(separator: "\n")
            }
        case .gemini:
            if let candidates = root["candidates"] as? [[String: Any]],
               let content = candidates.first?["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]] {
                return parts.compactMap { $0["text"] as? String }.joined()
            }
        case .ollama:
            if let msg = root["message"] as? [String: Any], let text = msg["content"] as? String { return text }
            if let text = root["response"] as? String { return text }
        }
        throw CloudAIClientError.emptyResponse
    }

    private static func extractErrorMessage(from data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let err = json["error"] as? [String: Any], let msg = err["message"] as? String {
                return String(msg.prefix(160))
            }
            if let errStr = json["error"] as? String { return String(errStr.prefix(160)) }
            if let msg = json["message"] as? String { return String(msg.prefix(160)) }
        }
        return String((String(data: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
    }
}
