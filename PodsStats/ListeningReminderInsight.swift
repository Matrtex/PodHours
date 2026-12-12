import Foundation
import NaturalLanguage

/// 只将汇总数字交给本机模型。记录日用于区分两次任务，读取时间变化无需重复推理。
struct ListeningReminderInsight: Equatable {
    private let day: String
    private let aggregates: String
    let locale: Locale

    init(summary: ListeningReminder.Summary, locale: Locale) {
        day = summary.day
        self.locale = locale
        let number = FloatingPointFormatStyle<Double>.number.locale(Locale(identifier: "en_US_POSIX"))
            .precision(.fractionLength(1)).grouping(.never)
        var rows = [
            "Total listening minutes: \((summary.seconds / 60).formatted(number))",
            "Listening sessions: \(summary.sessions)"
        ]
        if let level = summary.averageDecibels {
            rows.append("Measured mean headphone audio level in dB: \(level.formatted(number))")
        }
        aggregates = rows.joined(separator: "\n")
    }

    @MainActor
    func generate() async -> String? {
        guard !Task.isCancelled else { return nil }
        if ListeningAnalysisModel.status(for: locale) == .ready,
           let result = try? await ListeningAnalysisModel.generate(aggregates, locale: locale),
           let text = notificationText(result) {
            return text
        }
        guard !Task.isCancelled, await ListeningOfflineModel.shared.isInstalled(),
              let result = try? await ListeningOfflineModel.shared.generate(aggregates, locale: locale) else {
            return nil
        }
        return notificationText(result)
    }

    /// 锁屏只展示完整短句，过长或包含模型控制标记时由统计摘要接替。
    private func notificationText(_ result: String) -> String? {
        let text = result.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !text.isEmpty, !text.contains("<|") else { return nil }
        if text.count <= 160 { return text }
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        let sentence = text[tokenizer.tokenRange(at: text.startIndex)]
        guard !sentence.isEmpty, sentence.count <= 160 else { return nil }
        return String(sentence)
    }
}
