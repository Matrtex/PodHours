// 本地 llama.cpp / Qwen2.5 离线模型管理与推理桥接。

import CryptoKit
import Foundation
import PodsStatsOfflineModel

enum ListeningOfflineModelError: LocalizedError {
    case wrongFile, unavailable, busy, generate

    var errorDescription: String? {
        switch self {
        case .wrongFile: return L10n.text("请选择官方 Qwen2.5-0.5B-Instruct Q4_0 GGUF 文件。")
        case .unavailable: return L10n.text("本地 Qwen 模型尚未导入。")
        case .busy: return L10n.text("已有 Qwen 解读正在运行。")
        case .generate: return L10n.text("分析生成失败，请重试。")
        }
    }
}

actor ListeningOfflineModel {
    static let shared = ListeningOfflineModel()
    static let downloadPage = URL(string: "https://www.modelscope.cn/models/Qwen/Qwen2.5-0.5B-Instruct-GGUF/files")!
    private static let size = 428_730_208
    private static let sha256 = "7671c0c304e6ce5a7fc577bcb12aba01e2c155cc2efd29b2213c95b18edaf6ed"
    private var isGenerating = false

    func isInstalled() -> Bool {
        guard let url = try? modelURL() else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    func install(from source: URL) throws {
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let values = try source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values.isRegularFile == true, values.fileSize == Self.size else {
            throw ListeningOfflineModelError.wrongFile
        }

        let manager = FileManager.default
        let destination = try modelURL()
        guard !manager.fileExists(atPath: destination.path) else { return }
        var directory = destination.deletingLastPathComponent()
        #if os(macOS)
        let attributes: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #else
        let attributes: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
        #endif
        try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: attributes)
        var resources = URLResourceValues()
        resources.isExcludedFromBackup = true
        try directory.setResourceValues(resources)

        let partial = directory.appendingPathComponent(UUID().uuidString).appendingPathExtension("part")
        guard manager.createFile(atPath: partial.path, contents: nil, attributes: attributes) else {
            throw CocoaError(.fileWriteUnknown)
        }
        defer { try? manager.removeItem(at: partial) }

        // 边复制边校验固定权重。完整校验之前不会把临时文件交给推理引擎。
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        let output = try FileHandle(forWritingTo: partial)
        var hash = SHA256()
        var count = 0
        do {
            while let bytes = try input.read(upToCount: 1_048_576), !bytes.isEmpty {
                try Task.checkCancellation()
                count += bytes.count
                guard count <= Self.size else { throw ListeningOfflineModelError.wrongFile }
                hash.update(data: bytes)
                try output.write(contentsOf: bytes)
            }
            try output.close()
        } catch {
            try? output.close()
            throw error
        }
        let digest = hash.finalize().map { String(format: "%02x", $0) }.joined()
        guard count == Self.size, digest == Self.sha256 else { throw ListeningOfflineModelError.wrongFile }
        try Task.checkCancellation()
        try manager.moveItem(at: partial, to: destination)
    }

    func remove() throws {
        guard !isGenerating else { throw ListeningOfflineModelError.busy }
        let url = try modelURL()
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    func generate(_ aggregates: String, locale: Locale) async throws -> String {
        guard !isGenerating else { throw ListeningOfflineModelError.busy }
        let url = try modelURL()
        guard FileManager.default.fileExists(atPath: url.path) else { throw ListeningOfflineModelError.unavailable }
        let job = try OfflineModelJob()
        let instruction: String
        let languageCode = locale.identifier.replacingOccurrences(of: "_", with: "-").lowercased()
        if languageCode.hasPrefix("zh") {
            let language = languageCode.contains("hant") ? "繁體中文" : "简体中文"
            instruction = "请用\(language)写两到三句简短的聆听报告解读。只根据提供的统计数字，不推测听过的内容、设备或健康状况。"
        } else {
            let language = Locale(identifier: "en_US").localizedString(forIdentifier: locale.identifier) ?? locale.identifier
            instruction = "Summarize listening statistics in \(language) in two or three short sentences. Use only the aggregated facts given to you. Do not infer content, devices, or health conditions."
        }
        let safeUserInput = Self.boundedUTF8(aggregates, maxBytes: 3600)
        let prompt = """
            <|im_start|>system
            \(instruction)<|im_end|>
            <|im_start|>user
            \(safeUserInput)<|im_end|>
            <|im_start|>assistant

            """
        isGenerating = true
        defer { isGenerating = false }
        return try await withTaskCancellationHandler {
            try await Task.detached(priority: .userInitiated) {
                try job.generate(modelURL: url, prompt: prompt)
            }.value
        } onCancel: {
            job.cancel()
        }
    }

    private static func boundedUTF8(_ text: String, maxBytes: Int) -> String {
        guard text.utf8.count > maxBytes, maxBytes > 16 else { return text }
        var end = text.startIndex
        var count = 0
        for idx in text.indices {
            let next = text.index(after: idx)
            let bytes = text[idx..<next].utf8.count
            if count + bytes > maxBytes - 3 { break }
            count += bytes
            end = next
        }
        return String(text[..<end]) + "…"
    }

    private func modelURL() throws -> URL {
        let appSupport = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                     appropriateFor: nil, create: true)
        #if os(macOS)
        let root = appSupport.appendingPathComponent(Bundle.main.bundleIdentifier ?? "PodsStats", isDirectory: true)
        #else
        let root = appSupport
        #endif
        return root.appendingPathComponent("OfflineModels", isDirectory: true)
            .appendingPathComponent("qwen2.5-0.5b-instruct-q4_0.gguf")
    }
}

// Swift 任务和 C++ 推理线程通过原子取消标志共享这一请求。
private final class OfflineModelJob: @unchecked Sendable {
    private let handle: OpaquePointer

    init() throws {
        guard let handle = pods_stats_model_job_create() else { throw ListeningOfflineModelError.generate }
        self.handle = handle
    }

    deinit { pods_stats_model_job_free(handle) }

    func cancel() { pods_stats_model_job_cancel(handle) }

    func generate(modelURL: URL, prompt: String) throws -> String {
        var bytes = Array(repeating: CChar(0), count: 8_192)
        let count = modelURL.withUnsafeFileSystemRepresentation { path -> Int32 in
            guard let path else { return -1 }
            return prompt.withCString { text in
                bytes.withUnsafeMutableBufferPointer { buffer in
                    pods_stats_model_generate(handle, path, text, buffer.baseAddress, Int32(buffer.count))
                }
            }
        }
        guard count > 0, Int(count) < bytes.count else { throw ListeningOfflineModelError.generate }
        let text = String(decoding: bytes.prefix(Int(count)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ListeningOfflineModelError.generate }
        return text
    }
}
