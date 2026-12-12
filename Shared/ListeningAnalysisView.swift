import SwiftUI

#if canImport(FoundationModels)
import FoundationModels
#endif

struct ListeningAnalysisButton: View {
    private let snapshot: ListeningAnalysisSummary
    @State private var isPresented = false

    init(report: DeviceStats, previousSeconds: Double? = nil) {
        snapshot = ListeningAnalysisSummary(report: report, previousSeconds: previousSeconds)
    }

    var body: some View {
        Button { isPresented = true } label: {
            Label(L10n.text("本地 AI 分析"), systemImage: "sparkles")
        }
        .sheet(isPresented: $isPresented) { ListeningAnalysisView(summary: snapshot) }
    }
}

private struct ListeningAnalysisSummary {
    private let totalMinutes: Double
    private let activeDays: Int
    private let sessionCount: Int
    private let minutesPerActiveDay: Double
    private let previousMinutes: Double?
    private let averageDecibels: Double?

    init(report: DeviceStats, previousSeconds: Double?) {
        totalMinutes = report.totalSeconds / 60
        activeDays = report.activeDayCount
        sessionCount = report.sessionCount
        minutesPerActiveDay = report.activeDayAverage / 60
        previousMinutes = previousSeconds.map { $0 / 60 }
        averageDecibels = report.measuredSeconds > 0 && report.avgDb.isFinite ? report.avgDb : nil
    }

    // 只整理白名单中的聚合指标。模型输入没有日期、设备名、标识或原始记录。
    var modelInput: String {
        let style = FloatingPointFormatStyle<Double>.number.locale(Locale(identifier: "en_US_POSIX"))
            .precision(.fractionLength(1)).grouping(.never)
        var rows = [
            "Total listening minutes: \(totalMinutes.formatted(style))",
            "Days with listening: \(activeDays)",
            "Listening sessions: \(sessionCount)",
            "Mean listening minutes per active day: \(minutesPerActiveDay.formatted(style))"
        ]
        if let previousMinutes {
            rows.append("Total listening minutes in the previous comparison period: \(previousMinutes.formatted(style))")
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
    @State private var status: ListeningAnalysisModel.Status = .checking
    @State private var phase: Phase = .idle

    private enum Phase {
        case idle
        case working(UUID)
        case finished(String)
        case failed

        var attempt: UUID? {
            if case .working(let id) = self { return id }
            return nil
        }
    }

    var body: some View {
        let attempt = phase.attempt
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch phase {
                    case .idle:
                        if status == .ready {
                            Button(L10n.text("生成分析"), action: start)
                                .buttonStyle(.borderedProminent)
                        } else {
                            Text(L10n.text(status.rawValue))
                                .foregroundStyle(.secondary)
                            if status.canRecheck {
                                Button(L10n.text("重新检查"), action: checkAvailability)
                                    .buttonStyle(.bordered)
                            }
                        }
                    case .working:
                        ProgressView(L10n.text("正在生成分析…"))
                        Button(L10n.text("取消"), role: .cancel) { phase = .idle }
                            .buttonStyle(.bordered)
                    case .finished(let content):
                        Text(verbatim: content)
                            .textSelection(.enabled)
                        Button(L10n.text("重新生成"), action: start)
                            .buttonStyle(.bordered)
                            .disabled(status != .ready)
                    case .failed:
                        Text(L10n.text("分析生成失败，请重试。"))
                            .foregroundStyle(.secondary)
                        Button(L10n.text("重试"), action: start)
                            .buttonStyle(.borderedProminent)
                    }
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            .navigationTitle(L10n.text("本地 AI 分析"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, idealWidth: 540, minHeight: 280, idealHeight: 420)
        #endif
        .onAppear(perform: checkAvailability)
        .onChange(of: scenePhase) { updated in
            if updated == .active { checkAvailability() }
        }
        .task(id: attempt) {
            guard let attempt else { return }
            do {
                let text = try await ListeningAnalysisModel.generate(summary, locale: L10n.locale)
                guard !Task.isCancelled, phase.attempt == attempt else { return }
                phase = .finished(text)
            } catch {
                guard !Task.isCancelled, phase.attempt == attempt else { return }
                checkAvailability()
                phase = status == .ready ? .failed : .idle
            }
        }
    }

    private func checkAvailability() {
        status = ListeningAnalysisModel.status(for: L10n.locale)
    }

    private func start() {
        checkAvailability()
        phase = status == .ready ? .working(UUID()) : .idle
    }
}

@MainActor
private enum ListeningAnalysisModel {
    enum Status: String {
        case ready
        case checking = "正在检查本地模型…"
        case incompatibleSystem = "本地分析需要系统版本 26 或更高。"
        case ineligibleDevice = "此设备暂不支持 Apple Intelligence。"
        case intelligenceDisabled = "请在系统设置中开启 Apple Intelligence。"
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

    static func generate(_ summary: ListeningAnalysisSummary, locale: Locale) async throws -> String {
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
                to: Prompt { summary.modelInput },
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
}
