import Foundation
import SwiftUI

/// 健康关联分析支持的五项 HealthKit 生理与活动指标。
enum HealthMetricKind: String, CaseIterable, Identifiable {
    case steps
    case exercise
    case sleep
    case restingHeartRate
    case hrv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .steps: return L10n.text("步数")
        case .exercise: return L10n.text("运动时间")
        case .sleep: return L10n.text("睡眠")
        case .restingHeartRate: return L10n.text("静息心率")
        case .hrv: return L10n.text("心率变异性")
        }
    }

    var symbol: String {
        switch self {
        case .steps: return "figure.walk"
        case .exercise: return "flame.fill"
        case .sleep: return "bed.double.fill"
        case .restingHeartRate: return "heart.fill"
        case .hrv: return "waveform.path.ecg"
        }
    }

    var tint: Color {
        switch self {
        case .steps: return ListeningTheme.mint
        case .exercise: return ListeningTheme.amber
        case .sleep: return ListeningTheme.blue
        case .restingHeartRate: return ListeningTheme.rose
        case .hrv: return ListeningTheme.accent
        }
    }

    func extract(from day: HealthCorrelationSnapshot.Day) -> Double? {
        switch self {
        case .steps: return day.steps
        case .exercise: return day.exerciseMinutes
        case .sleep: return day.sleepHours
        case .restingHeartRate: return day.restingHeartRate
        case .hrv: return day.heartRateVariability
        }
    }

    func formatValue(_ value: Double) -> String {
        switch self {
        case .steps:
            return L10n.format("%@ 步", value.formatted(.number.locale(L10n.locale).precision(.fractionLength(0))))
        case .exercise:
            return "\(value.formatted(.number.locale(L10n.locale).precision(.fractionLength(0)))) min"
        case .sleep:
            return "\(value.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))) h"
        case .restingHeartRate:
            return "\(value.formatted(.number.locale(L10n.locale).precision(.fractionLength(0)))) BPM"
        case .hrv:
            return "\(value.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))) ms"
        }
    }
}

/// Pearson 相关系数的方向与强弱分级。
enum CorrelationStrength: Equatable {
    case insufficient
    case negligible
    case weak(positive: Bool)
    case moderate(positive: Bool)
    case strong(positive: Bool)

    init(coefficient: Double?) {
        guard let value = coefficient, value.isFinite else {
            self = .insufficient
            return
        }
        let magnitude = abs(value)
        let positive = value >= 0
        switch magnitude {
        case 0.55...: self = .strong(positive: positive)
        case 0.30..<0.55: self = .moderate(positive: positive)
        case 0.15..<0.30: self = .weak(positive: positive)
        default: self = .negligible
        }
    }

    var isMeaningful: Bool {
        switch self {
        case .weak, .moderate, .strong: return true
        case .insufficient, .negligible: return false
        }
    }

    var isStrongOrModerate: Bool {
        switch self {
        case .moderate, .strong: return true
        default: return false
        }
    }

    var isPositive: Bool? {
        switch self {
        case .weak(let positive), .moderate(let positive), .strong(let positive):
            return positive
        case .insufficient, .negligible:
            return nil
        }
    }

    var badgeText: String {
        switch self {
        case .insufficient: return L10n.text("数据不足")
        case .negligible: return L10n.text("基本无关联")
        case .weak(true): return L10n.text("轻微正相关")
        case .weak(false): return L10n.text("轻微负相关")
        case .moderate(true): return L10n.text("中等正相关")
        case .moderate(false): return L10n.text("中等负相关")
        case .strong(true): return L10n.text("明显正相关")
        case .strong(false): return L10n.text("明显负相关")
        }
    }

    var badgeTint: Color {
        switch self {
        case .insufficient, .negligible: return ListeningTheme.secondary
        case .weak(true), .moderate(true), .strong(true): return ListeningTheme.mint
        case .weak(false), .moderate(false), .strong(false): return ListeningTheme.amber
        }
    }
}

/// 高/低聆听日（或聆听日/未聆听日）的分组均值对比。
struct ListeningGroupComparison {
    let usesActiveVsIdle: Bool
    let thresholdMinutes: Double
    let highAverage: Double
    let lowAverage: Double
    let highCount: Int
    let lowCount: Int

    var delta: Double { highAverage - lowAverage }

    var deltaPercent: Double? {
        guard lowAverage > 0.0001 else { return nil }
        return (highAverage - lowAverage) / lowAverage * 100
    }

    func summaryLine(for kind: HealthMetricKind) -> String {
        let highLabel = usesActiveVsIdle ? L10n.text("聆听日") : L10n.text("高聆听日")
        let lowLabel = usesActiveVsIdle ? L10n.text("未聆听日") : L10n.text("低聆听日")
        let highText = kind.formatValue(highAverage)
        let lowText = kind.formatValue(lowAverage)
        if let pct = deltaPercent, abs(pct) >= 1 {
            let sign = pct >= 0 ? "+" : ""
            let pctText = "\(sign)\(pct.formatted(.number.locale(L10n.locale).precision(.fractionLength(0))))%"
            return L10n.format("%@ %@ · %@ %@（%@）", highLabel, highText, lowLabel, lowText, pctText)
        }
        return L10n.format("%@ %@ · %@ %@", highLabel, highText, lowLabel, lowText)
    }
}

/// 单项健康指标的统计结果与人类可读解读。
struct HealthMetricFinding: Identifiable {
    let kind: HealthMetricKind
    let coefficient: Double?
    let count: Int
    let strength: CorrelationStrength
    let comparison: ListeningGroupComparison?
    let interpretation: String

    var id: HealthMetricKind { kind }
}

/// 综合建议条目。
struct HealthInsightBullet: Identifiable {
    let id: String
    let symbol: String
    let tint: Color
    let text: String
}

/// 面向用户的健康关联完整分析结论报告。
struct HealthCorrelationReport {
    let headline: String
    let confidenceLabel: String
    let confidenceLow: Bool
    let summary: String
    let highlights: [HealthInsightBullet]
    let findings: [HealthMetricFinding]
    let averageListeningMinutes: Double?
}

/// 基于本地统计学计算（Pearson 相关 + 分组均值对比 + 场景规则）生成可解释分析结论。
enum HealthCorrelationAnalyzer {
    static func analyze(snapshot: HealthCorrelationSnapshot, listening: DeviceStats?) -> HealthCorrelationReport {
        let findings = HealthMetricKind.allCases.map { buildFinding(for: $0, in: snapshot) }
        let validFindings = findings.filter { $0.coefficient != nil }
        let maxCount = findings.map(\.count).max() ?? 0
        let activeListening = snapshot.days.compactMap { day -> Double? in
            guard let seconds = day.listeningSeconds, seconds > 0 else { return nil }
            return seconds / 60
        }
        let averageListeningMinutes = activeListening.isEmpty
            ? nil
            : activeListening.reduce(0, +) / Double(activeListening.count)

        let confidenceLow = validFindings.isEmpty || maxCount < 7
        let confidenceLabel: String
        if validFindings.isEmpty {
            confidenceLabel = L10n.text("对齐样本不足")
        } else if maxCount < 7 {
            confidenceLabel = L10n.format("样本较少（最多 %lld 天）", Int64(maxCount))
        } else {
            confidenceLabel = L10n.format("基于 %lld 天对齐数据", Int64(maxCount))
        }

        let ranked = validFindings
            .filter { $0.strength.isMeaningful }
            .sorted { abs($0.coefficient ?? 0) > abs($1.coefficient ?? 0) }
        let primary = ranked.first
        let secondary = ranked.dropFirst().first

        let headline = makeHeadline(primary: primary, validCount: validFindings.count)
        let summary = makeSummary(
            primary: primary,
            secondary: secondary,
            validCount: validFindings.count,
            maxCount: maxCount,
            averageListeningMinutes: averageListeningMinutes
        )
        let highlights = makeHighlights(
            snapshot: snapshot,
            listening: listening,
            findings: findings,
            ranked: ranked,
            averageListeningMinutes: averageListeningMinutes,
            confidenceLow: confidenceLow
        )

        return HealthCorrelationReport(
            headline: headline,
            confidenceLabel: confidenceLabel,
            confidenceLow: confidenceLow,
            summary: summary,
            highlights: highlights,
            findings: findings,
            averageListeningMinutes: averageListeningMinutes
        )
    }

    private static func buildFinding(for kind: HealthMetricKind, in snapshot: HealthCorrelationSnapshot) -> HealthMetricFinding {
        let activePairs = snapshot.days.compactMap { day -> (Double, Double)? in
            guard let listening = day.listeningSeconds, listening > 0, listening.isFinite,
                  let metric = kind.extract(from: day), metric.isFinite else { return nil }
            return (listening / 60, metric)
        }
        let allPairs = snapshot.days.compactMap { day -> (Double, Double)? in
            guard let metric = kind.extract(from: day), metric.isFinite else { return nil }
            let minutes = max(0, (day.listeningSeconds ?? 0) / 60)
            return (minutes, metric)
        }
        // 优先使用同时有聆听记录与健康指标的日期；若有效聆听重叠不足 5 天且周期内存在未聆听对比日，则纳入 0 聆听日。
        let pairs: [(Double, Double)]
        if activePairs.count >= 5 {
            pairs = activePairs
        } else if snapshot.listeningDays >= 2, allPairs.count > activePairs.count, allPairs.count >= 5 {
            pairs = allPairs
        } else {
            pairs = activePairs
        }

        let coefficient = pearson(pairs)
        let strength = CorrelationStrength(coefficient: coefficient)
        let comparison = buildComparison(for: kind, in: snapshot)
        let interpretation = interpret(kind: kind, strength: strength, count: pairs.count)
        return HealthMetricFinding(
            kind: kind,
            coefficient: coefficient,
            count: pairs.count,
            strength: strength,
            comparison: comparison,
            interpretation: interpretation
        )
    }

    private static func pearson(_ pairs: [(Double, Double)]) -> Double? {
        guard pairs.count >= 3 else { return nil }
        let count = Double(pairs.count)
        let xMean = pairs.map(\.0).reduce(0, +) / count
        let yMean = pairs.map(\.1).reduce(0, +) / count
        let numerator = pairs.reduce(0) { $0 + ($1.0 - xMean) * ($1.1 - yMean) }
        let xVariance = pairs.reduce(0) { $0 + pow($1.0 - xMean, 2) }
        let yVariance = pairs.reduce(0) { $0 + pow($1.1 - yMean, 2) }
        let denominator = sqrt(xVariance * yVariance)
        guard denominator > 0 else { return nil }
        return min(1, max(-1, numerator / denominator))
    }

    private static func buildComparison(for kind: HealthMetricKind, in snapshot: HealthCorrelationSnapshot) -> ListeningGroupComparison? {
        let withMetric = snapshot.days.compactMap { day -> (Double, Double)? in
            guard let metric = kind.extract(from: day), metric.isFinite else { return nil }
            return (max(0, (day.listeningSeconds ?? 0) / 60), metric)
        }
        let active = withMetric.filter { $0.0 > 0 }
        let idle = withMetric.filter { $0.0 == 0 }
        if active.count >= 3, idle.count >= 3 {
            let highAvg = active.map(\.1).reduce(0, +) / Double(active.count)
            let lowAvg = idle.map(\.1).reduce(0, +) / Double(idle.count)
            return ListeningGroupComparison(
                usesActiveVsIdle: true,
                thresholdMinutes: 0,
                highAverage: highAvg,
                lowAverage: lowAvg,
                highCount: active.count,
                lowCount: idle.count
            )
        }
        guard active.count >= 6 else { return nil }
        let sorted = active.sorted { $0.0 < $1.0 }
        let mid = sorted.count / 2
        let lowGroup = Array(sorted.prefix(mid))
        let highGroup = Array(sorted.suffix(sorted.count - mid))
        guard !lowGroup.isEmpty, !highGroup.isEmpty, highGroup[0].0 > lowGroup[0].0 else { return nil }
        let highAvg = highGroup.map(\.1).reduce(0, +) / Double(highGroup.count)
        let lowAvg = lowGroup.map(\.1).reduce(0, +) / Double(lowGroup.count)
        return ListeningGroupComparison(
            usesActiveVsIdle: false,
            thresholdMinutes: highGroup[0].0,
            highAverage: highAvg,
            lowAverage: lowAvg,
            highCount: highGroup.count,
            lowCount: lowGroup.count
        )
    }

    private static func interpret(kind: HealthMetricKind, strength: CorrelationStrength, count: Int) -> String {
        guard strength != .insufficient else {
            return count == 0
                ? L10n.text("所选期间内未读取到该项健康数据，暂无法分析。")
                : L10n.text("重叠记录少于 3 天或数值无波动，暂无法计算趋势。")
        }
        guard let positive = strength.isPositive else {
            switch kind {
            case .steps: return L10n.text("聆听时长与每日步数没有明显同步波动，动静场景较为均衡。")
            case .exercise: return L10n.text("聆听时长与运动时长相对独立，无明显相互影响。")
            case .sleep: return L10n.text("聆听时长与睡眠时长未见明显线性关联，作息较为稳定。")
            case .restingHeartRate: return L10n.text("聆听时长与静息心率整体平稳，未观察到明显同向变化。")
            case .hrv: return L10n.text("聆听时长与心率变异性无明显同步波动。")
            }
        }
        switch (kind, positive) {
        case (.steps, true):
            return L10n.text("听得越久的日子步数通常越多，说明耳机常伴随通勤、散步或外出活动。")
        case (.steps, false):
            return L10n.text("听得越久的日子步数相对偏少，聆听更集中在久坐办公、学习或居家静听时段。")
        case (.exercise, true):
            return L10n.text("耳机使用时长与运动时长正向同步，运动锻炼时常有音频陪伴。")
        case (.exercise, false):
            return L10n.text("高聆听日的运动时间相对更少，长时间佩戴耳机时可穿插起身活动。")
        case (.sleep, true):
            return L10n.text("聆听较多的日子睡眠时长整体更充足，当前听音节奏与作息较为协调。")
        case (.sleep, false):
            return L10n.text("聆听越久的日子睡眠往往略短，建议留意夜间听音是否推迟了入睡时间。")
        case (.restingHeartRate, true):
            return L10n.text("高聆听日静息心率略偏高，可能与高强度工作、忙碌或休息偏少同步出现。")
        case (.restingHeartRate, false):
            return L10n.text("高聆听日静息心率更趋平稳偏低，音频可能更多用于放松或舒缓时刻。")
        case (.hrv, true):
            return L10n.text("高聆听日心率变异性（HRV）相对更高，往往对应较放松或恢复状态更好的日子。")
        case (.hrv, false):
            return L10n.text("高聆听日心率变异性（HRV）略偏低，常与忙碌、久坐或疲劳日重合，注意适时休息。")
        }
    }

    private static func makeHeadline(primary: HealthMetricFinding?, validCount: Int) -> String {
        guard validCount > 0 else {
            return L10n.text("重叠数据不足，暂未形成稳定结论")
        }
        guard let primary, let positive = primary.strength.isPositive else {
            return L10n.text("聆听习惯与各项健康指标总体平稳独立")
        }
        switch (primary.kind, positive) {
        case (.steps, true), (.exercise, true):
            return L10n.text("你的耳机使用更常伴随通勤与活动场景")
        case (.steps, false), (.exercise, false):
            return L10n.text("你的聆听主要集中在久坐或室内静听场景")
        case (.sleep, false):
            return L10n.text("较长的聆听时间往往伴随着偏短的睡眠")
        case (.sleep, true):
            return L10n.text("聆听较多的日子整体睡眠也更充足")
        case (.restingHeartRate, false), (.hrv, true):
            return L10n.text("高聆听日整体更偏向放松与平稳恢复状态")
        case (.restingHeartRate, true), (.hrv, false):
            return L10n.text("高聆听日多与高负荷或偏疲劳的日子重合")
        }
    }

    private static func makeSummary(
        primary: HealthMetricFinding?,
        secondary: HealthMetricFinding?,
        validCount: Int,
        maxCount: Int,
        averageListeningMinutes: Double?
    ) -> String {
        guard validCount > 0 else {
            return L10n.text("所选时间范围内，同时包含耳机聆听与健康数据的天数少于 3 天。建议切换到「近 30 天」或「近 90 天」，或在系统健康权限中开启更多指标后再分析。")
        }
        var parts: [String] = []
        if let primary, let coeff = primary.coefficient {
            let rText = formatSignedCoefficient(coeff)
            parts.append(L10n.format(
                "在 %lld 项可对比指标中，与聆听时长关联最明显的是「%@」（%@，r = %@）。",
                Int64(validCount), primary.kind.title, primary.strength.badgeText, rText
            ))
            if let comp = primary.comparison {
                parts.append(L10n.format("%@。", comp.summaryLine(for: primary.kind)))
            }
            if let secondary, let secCoeff = secondary.coefficient, secondary.strength.isStrongOrModerate {
                parts.append(L10n.format(
                    "其次与「%@」呈%@（r = %@）。",
                    secondary.kind.title, secondary.strength.badgeText, formatSignedCoefficient(secCoeff)
                ))
            }
        } else {
            parts.append(L10n.format(
                "已对齐 %lld 项健康指标（最多 %lld 天），各项相关系数均接近 0，说明你的日常听音时长与步数、运动、睡眠或心率波动基本相互独立。",
                Int64(validCount), Int64(maxCount)
            ))
        }
        if let avgMin = averageListeningMinutes, avgMin >= 1 {
            parts.append(L10n.format("有聆听记录的日子日均佩戴约 %@。", Fmt.hm(avgMin * 60)))
        }
        return parts.joined(separator: " ")
    }

    private static func makeHighlights(
        snapshot: HealthCorrelationSnapshot,
        listening: DeviceStats?,
        findings: [HealthMetricFinding],
        ranked: [HealthMetricFinding],
        averageListeningMinutes: Double?,
        confidenceLow: Bool
    ) -> [HealthInsightBullet] {
        var bullets: [HealthInsightBullet] = []

        if let top = ranked.first {
            bullets.append(HealthInsightBullet(
                id: "primary-\(top.kind.rawValue)",
                symbol: top.kind.symbol,
                tint: top.kind.tint,
                text: top.interpretation
            ))
        }

        if let sleep = snapshot.averageSleepHours, sleep < 6.5 {
            bullets.append(HealthInsightBullet(
                id: "sleep-short",
                symbol: "moon.zzz.fill",
                tint: ListeningTheme.blue,
                text: L10n.format(
                    "本期日均睡眠约 %@ h，偏少于常规 7–8 小时区间；睡前可尝试设定定时停止播放，减少熬夜戴耳机。",
                    sleep.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))
                )
            ))
        } else if let sleepFinding = findings.first(where: { $0.kind == .sleep }),
                  sleepFinding.strength.isPositive == false,
                  ranked.first?.kind != .sleep {
            bullets.append(HealthInsightBullet(
                id: "sleep-neg",
                symbol: "moon.stars.fill",
                tint: ListeningTheme.blue,
                text: sleepFinding.interpretation
            ))
        }

        if let steps = snapshot.averageSteps, steps < 4_500,
           let avgMin = averageListeningMinutes, avgMin >= 90 {
            bullets.append(HealthInsightBullet(
                id: "sedentary-listening",
                symbol: "figure.stand",
                tint: ListeningTheme.amber,
                text: L10n.text("本期日均步数偏少且单日聆听较久，建议每戴耳机 60 分钟摘下休息并起身走动片刻。")
            ))
        }

        if let listening, listening.measuredSeconds > 0, listening.avgDb >= 78 {
            bullets.append(HealthInsightBullet(
                id: "loud-audio",
                symbol: "ear.badge.waveform",
                tint: ListeningTheme.rose,
                text: L10n.format(
                    "历史平均耳机音量约 %@ dB，在通勤或运动等嘈杂环境下建议优先开启降噪而非调高音量。",
                    listening.avgDb.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))
                )
            ))
        }

        if confidenceLow {
            bullets.append(HealthInsightBullet(
                id: "sample-hint",
                symbol: "calendar.badge.clock",
                tint: ListeningTheme.secondary,
                text: L10n.text("当前重叠天数偏少，统计波动较大；切换到「近 30 天」或「近 90 天」可获得更稳健的趋势结论。")
            ))
        }

        if bullets.isEmpty {
            bullets.append(HealthInsightBullet(
                id: "balanced-default",
                symbol: "checkmark.seal.fill",
                tint: ListeningTheme.mint,
                text: L10n.text("当前聆听节奏与日常活动、作息及恢复指标整体平衡，保持规律的摘机休息即可。")
            ))
        }

        return Array(bullets.prefix(3))
    }

    static func formatSignedCoefficient(_ value: Double) -> String {
        let formatted = abs(value).formatted(.number.locale(L10n.locale).precision(.fractionLength(2)))
        if value > 0.004 { return "+\(formatted)" }
        if value < -0.004 { return "-\(formatted)" }
        return formatted
    }
}
