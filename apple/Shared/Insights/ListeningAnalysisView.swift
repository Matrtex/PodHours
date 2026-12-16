// 本机 AI 聆听洞察视图（优先 Apple Foundation Models，兼容离线模型）。

import SwiftUI
import UniformTypeIdentifiers

#if canImport(FoundationModels)
import FoundationModels
#endif

struct ListeningAnalysisButton<LabelContent: View>: View {
    private let snapshot: ListeningAnalysisSummary
    private let labelContent: () -> LabelContent
    @State private var isPresented = false

    init(report: DeviceStats, history: DeviceStats, range: Range<Date>?, previousSeconds: Double?,
         @ViewBuilder label: @escaping () -> LabelContent) {
        snapshot = ListeningAnalysisSummary(report: report, history: history, range: range, previousSeconds: previousSeconds)
        labelContent = label
    }

    var body: some View {
        Button { isPresented = true } label: {
            labelContent()
        }
        .sheet(isPresented: $isPresented) { ListeningAnalysisView(summary: snapshot) }
    }
}

extension ListeningAnalysisButton where LabelContent == Label<Text, Image> {
    init(report: DeviceStats, history: DeviceStats, range: Range<Date>?, previousSeconds: Double?) {
        self.init(report: report, history: history, range: range, previousSeconds: previousSeconds) {
            Label(L10n.text("聆听分析"), systemImage: "sparkles")
        }
    }
}

private struct ListeningAnalysisSummary {
    let totalSeconds: Double
    let activeDays: Int
    let reportDays: Int?
    let sessionCount: Int
    let activeDayAverage: Double
    let averageSessionSeconds: Double
    let previousSeconds: Double?
    let historicalPeak: (day: String, seconds: Double)?
    let averageDecibels: Double?
    let loudFraction: Double?

    init(report: DeviceStats, history: DeviceStats, range: Range<Date>?, previousSeconds: Double?) {
        totalSeconds = report.totalSeconds
        activeDays = report.activeDayCount
        reportDays = Self.dayCount(from: range?.lowerBound ?? report.first, to: range?.upperBound ?? report.last)
        sessionCount = report.sessionCount
        activeDayAverage = report.activeDayAverage
        averageSessionSeconds = report.avgSessionSeconds
        self.previousSeconds = previousSeconds.flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
        historicalPeak = history.library.longestDay
        averageDecibels = report.measuredSeconds > 0 && report.avgDb.isFinite ? report.avgDb : nil
        loudFraction = report.measuredSeconds > 0 ? report.ge80Percent / 100 : nil
    }

    private static func dayCount(from start: Date?, to end: Date?) -> Int? {
        guard let start, let end, end > start else { return nil }
        let calendar = StatsEngine().calendar
        let firstDay = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: end.addingTimeInterval(-0.001))
        let days = calendar.dateComponents([.day], from: firstDay, to: lastDay).day ?? 0
        return max(1, days + 1)
    }

    // 只整理白名单中的聚合指标。模型输入没有日期、设备名、标识或原始记录。
    var modelInput: String {
        let style = FloatingPointFormatStyle<Double>.number.locale(Locale(identifier: "en_US_POSIX"))
            .precision(.fractionLength(1)).grouping(.never)
        var rows = [
            "Total listening minutes: \((totalSeconds / 60).formatted(style))",
            "Days with listening: \(activeDays)",
            "Listening sessions: \(sessionCount)",
            "Mean listening minutes per active day: \((activeDayAverage / 60).formatted(style))"
        ]
        if let previousSeconds {
            rows.append("Total listening minutes in the previous comparison period: \((previousSeconds / 60).formatted(style))")
        }
        if let averageDecibels {
            rows.append("Measured mean headphone audio level in dB: \(averageDecibels.formatted(style))")
        }
        return rows.joined(separator: "\n")
    }
}

private struct ListeningAnalysisView: View {
    let summary: ListeningAnalysisSummary
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var cloudStore = CloudAISettingsStore.shared
    @State private var status: ListeningAnalysisModel.Status = .checking
    @State private var phase: Phase = .idle
    @State private var hasOfflineModel = false
    @State private var selectingModel = false
    @State private var confirmRemoval = false
    @State private var importingModel: URL?
    @State private var modelFileError: String?
    @State private var showingCloudSettings = false

    private enum Provider: Equatable {
        case apple, qwen, cloud(String)

        var title: String {
            switch self {
            case .apple: return "Apple Intelligence"
            case .qwen: return "Qwen2.5-0.5B-Instruct"
            case .cloud(let label): return label
            }
        }
    }

    private enum Phase {
        case idle
        case working(UUID, Provider)
        case finished(String, Provider)
        case failed(String)

        var attempt: UUID? {
            if case .working(let id, _) = self { return id }
            return nil
        }
    }

    var body: some View {
        let attempt = phase.attempt
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    statisticalAnalysis
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                    modelAnalysis
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                    ListeningChatSection(
                        aggregates: summary.modelInput,
                        canUseAppleAI: status == .ready,
                        hasOfflineQwen: hasOfflineModel,
                        onOpenCloudSettings: { showingCloudSettings = true }
                    )
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .navigationTitle(L10n.text("聆听分析"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCloudSettings = true
                    } label: {
                        Label(L10n.text("云端终结点"), systemImage: "network")
                    }
                }
            }
        }
        .sheet(isPresented: $showingCloudSettings) {
            NavigationStack {
                CloudAISettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(L10n.text("完成")) { showingCloudSettings = false }
                        }
                    }
            }
            #if os(macOS)
            .frame(minWidth: 420, idealWidth: 500, minHeight: 420, idealHeight: 520)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 400, idealWidth: 540, minHeight: 280, idealHeight: 420)
        #endif
        .onAppear(perform: checkAvailability)
        .onChange(of: scenePhase) { updated in
            if updated == .active {
                checkAvailability()
                Task { await refreshModelStatus() }
            }
        }
        .task { await refreshModelStatus() }
        .task(id: attempt) {
            guard case .working(let id, let provider) = phase, attempt == id else { return }
            do {
                let text: String
                var resolvedProvider = provider
                switch provider {
                case .apple:
                    text = try await ListeningAnalysisModel.generate(summary.modelInput, locale: L10n.locale)
                case .qwen:
                    text = try await ListeningOfflineModel.shared.generate(summary.modelInput, locale: L10n.locale)
                case .cloud:
                    let usedConfig = cloudStore.config
                    let reply = try await CloudAIClient.generateInsight(
                        config: usedConfig,
                        aggregates: summary.modelInput,
                        locale: L10n.locale
                    )
                    cloudStore.markVerified(for: usedConfig)
                    text = reply.text
                    resolvedProvider = .cloud("\(usedConfig.apiProtocol.title) · \(reply.model) · \(reply.elapsedMs) ms")
                }
                guard !Task.isCancelled, phase.attempt == id else { return }
                phase = .finished(text, resolvedProvider)
            } catch {
                guard !Task.isCancelled, phase.attempt == id else { return }
                checkAvailability()
                if provider == .apple && status != .ready {
                    phase = .idle
                } else {
                    phase = .failed((error as? LocalizedError)?.errorDescription
                                    ?? L10n.text("分析生成失败，请重试。"))
                }
            }
        }
        .fileImporter(isPresented: $selectingModel, allowedContentTypes: [UTType(filenameExtension: "gguf") ?? .data]) { result in
            switch result {
            case .success(let url): importingModel = url
            case .failure(let error): modelFileError = error.localizedDescription
            }
        }
        .task(id: importingModel) {
            guard let importingModel else { return }
            do {
                try await ListeningOfflineModel.shared.install(from: importingModel)
                await refreshModelStatus()
            } catch is CancellationError {
                return
            } catch {
                modelFileError = error.localizedDescription
            }
            self.importingModel = nil
        }
        .confirmationDialog(L10n.text("移除 Qwen 模型"), isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button(L10n.text("移除 Qwen 模型"), role: .destructive) {
                Task {
                    do {
                        try await ListeningOfflineModel.shared.remove()
                        await refreshModelStatus()
                    } catch {
                        modelFileError = error.localizedDescription
                    }
                }
            }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .alert(L10n.text("Qwen 模型文件"), isPresented: Binding(
            get: { modelFileError != nil },
            set: { if !$0 { modelFileError = nil } }
        )) {
            Button(L10n.text("关闭")) { modelFileError = nil }
        } message: {
            Text(modelFileError ?? "")
        }
    }

    private var statisticalAnalysis: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("本地统计"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.text("基于已载入的聆听记录"))
                .font(.caption)
                .foregroundStyle(.secondary)
            LabeledContent(L10n.text("聆听时长"), value: duration(summary.totalSeconds))
            if let prior = summary.previousSeconds {
                let difference = (summary.totalSeconds - prior) / prior
                LabeledContent(L10n.text("较上一等长周期"),
                               value: difference.formatted(.percent.locale(L10n.locale)
                                .precision(.fractionLength(1)).sign(strategy: .always(includingZero: false))))
                LabeledContent(L10n.text("上一周期时长"), value: duration(prior))
            }
            LabeledContent(L10n.text("活跃天数"), value: summary.activeDays.formatted(.number.locale(L10n.locale)))
            if let days = summary.reportDays {
                let share = Double(summary.activeDays) / Double(days)
                LabeledContent(L10n.text("活跃天数占比"), value: share.formatted(.percent.locale(L10n.locale)))
            }
            LabeledContent(L10n.text("活跃日均"), value: duration(summary.activeDayAverage))
            if summary.sessionCount > 0 {
                LabeledContent(L10n.text("佩戴次数"), value: summary.sessionCount.formatted(.number.locale(L10n.locale)))
                LabeledContent(L10n.text("平均每次"), value: duration(summary.averageSessionSeconds))
            }
            if let peak = summary.historicalPeak {
                LabeledContent(L10n.text("历史最长单日"), value: "\(duration(peak.seconds)) · \(peak.day)")
            }
            if let average = summary.averageDecibels {
                let level = average.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))
                LabeledContent(L10n.text("平均音量"), value: "\(level) dB")
            }
            if let fraction = summary.loudFraction {
                LabeledContent(L10n.text("已测时长中 ≥80 dB"), value: fraction.formatted(.percent.locale(L10n.locale)))
            }
        }
    }

    private var modelAnalysis: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("AI 智能分析"), systemImage: "sparkles")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button(L10n.text(
                    cloudStore.isConnectionVerified ? "已连接云端" : (cloudStore.config.isReady ? "已配置云端" : "配置云端 AI")
                )) {
                    showingCloudSettings = true
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .controlSize(.small)
                .buttonBorderShape(.capsule)
            }
            switch phase {
            case .idle: EmptyView()
            case .working:
                ProgressView(L10n.text("正在生成分析…"))
                Button(L10n.text("取消"), role: .cancel) { phase = .idle }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
            case .finished(let content, let provider):
                Text(provider.title).font(.caption).foregroundStyle(.secondary)
                Text(verbatim: content)
                    .textSelection(.enabled)
            case .failed(let message):
                Text(message)
                    .foregroundStyle(.secondary)
            }
            if phase.attempt == nil {
                if cloudStore.config.isReady {
                    Button(L10n.format("用云端 AI（%@）生成深度解读", cloudStore.config.trimmedModel)) {
                        start(.cloud(cloudStore.config.trimmedModel))
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                }
                if importingModel != nil {
                    ProgressView(L10n.text("正在校验并导入 Qwen 模型…"))
                } else if hasOfflineModel {
                    Button(L10n.text("用 Qwen 生成解读")) { start(.qwen) }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                    Button(L10n.text("移除 Qwen 模型"), role: .destructive) { confirmRemoval = true }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                } else {
                    Button(L10n.text("导入 Qwen 模型")) { selectingModel = true }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    Link(L10n.text("获取官方 Qwen 权重"), destination: ListeningOfflineModel.downloadPage)
                }
                if status == .ready {
                    Button(L10n.text("用 Apple Intelligence 生成解读")) { start(.apple) }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                } else {
                    Text(L10n.text(status.rawValue))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if status.canRecheck {
                        Button(L10n.text("重新检查"), action: checkAvailability)
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.capsule)
                    }
                }
            }
        }
    }

    private func duration(_ seconds: Double) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = StatsEngine().calendar
        calendar.locale = L10n.locale
        formatter.calendar = calendar
        formatter.allowedUnits = seconds < 60 ? [.second] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: seconds) ?? "—"
    }

    private func checkAvailability() {
        status = ListeningAnalysisModel.status(for: L10n.locale)
    }

    private func refreshModelStatus() async {
        hasOfflineModel = await ListeningOfflineModel.shared.isInstalled()
    }

    private func start(_ provider: Provider) {
        if provider == .apple {
            checkAvailability()
            guard status == .ready else { return }
        }
        phase = .working(UUID(), provider)
    }
}

@MainActor
enum ListeningAnalysisModel {
    enum Status: String {
        case ready
        case checking = "正在检查本地模型…"
        case incompatibleSystem = "AI 解读需要系统版本 26 或更高。"
        case ineligibleDevice = "此设备暂不支持 Apple Intelligence。"
        case intelligenceDisabled = "Apple Intelligence 尚未开启或当前不可用。"
        case modelNotReady = "本地模型正在准备，请稍后重试。"
        case unsupportedLanguage = "本地模型暂不支持当前应用语言。"
        case unavailable = "本地模型暂不可用。"

        var canRecheck: Bool {
            switch self {
            case .intelligenceDisabled, .modelNotReady, .unavailable: return true
            default: return false
            }
        }
    }

    private enum GenerationFailure: Error {
        case unavailable, emptyResponse
    }

    static func status(for locale: Locale) -> Status {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) {
            let model = SystemLanguageModel.default
            switch model.availability {
            case .available:
                return model.supportsLocale(locale) ? .ready : .unsupportedLanguage
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible: return .ineligibleDevice
                case .appleIntelligenceNotEnabled: return .intelligenceDisabled
                case .modelNotReady: return .modelNotReady
                @unknown default: return .unavailable
                }
            @unknown default: return .unavailable
            }
        }
        #endif
        return .incompatibleSystem
    }

    static func generate(_ aggregates: String, locale: Locale) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) {
            guard status(for: locale) == .ready else { throw GenerationFailure.unavailable }
            try Task.checkCancellation()
            let language = Locale(identifier: "en_US").localizedString(forIdentifier: locale.identifier) ?? locale.identifier
            let session = LanguageModelSession(model: SystemLanguageModel.default) {
                """
                Summarize these listening aggregates in \(language). Use two or three short plain-text observations.
                Use only the numbers provided. Mention a period-over-period change only if both totals are provided.
                Do not infer listening content, devices, demographics, hearing health, or activity beyond these metrics.
                """
            }
            let response = try await session.respond(
                to: Prompt { aggregates },
                options: GenerationOptions(temperature: 0.2, maximumResponseTokens: 320)
            )
            try Task.checkCancellation()
            let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { throw GenerationFailure.emptyResponse }
            return text
        }
        #endif
        throw GenerationFailure.unavailable
    }

    static func chat(_ conversationPrompt: String, locale: Locale) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) {
            guard status(for: locale) == .ready else { throw GenerationFailure.unavailable }
            try Task.checkCancellation()
            let language = Locale(identifier: "en_US").localizedString(forIdentifier: locale.identifier) ?? locale.identifier
            let session = LanguageModelSession(model: SystemLanguageModel.default) {
                """
                You are PodHours on-device listening analyst. Reply in \(language) concisely using only the provided aggregates.
                Do not invent numbers or give medical diagnoses.
                """
            }
            let response = try await session.respond(
                to: Prompt { conversationPrompt },
                options: GenerationOptions(temperature: 0.35, maximumResponseTokens: 420)
            )
            try Task.checkCancellation()
            let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { throw GenerationFailure.emptyResponse }
            return text
        }
        #endif
        throw GenerationFailure.unavailable
    }
}
