// 统计页「听力健康」8 周 WHO 走势、调低 3 dB 听力风险估算与可选降噪评估卡片。

import SwiftUI

struct HearingHealthPanel: View {
    let lifetime: DeviceStats
    let anchor: Date
    let engine: StatsEngine

    private struct WeekBucket: Identifiable {
        let id: Int
        let label: String
        let usageRatio: Double
        let hours: Double
        let avgDb: Double?
    }

    var body: some View {
        let weeks = computeLast8Weeks()
        let currentUsage = weeks.last?.usageRatio ?? 0
        let activeWeeks = weeks.filter { $0.hours > 0 }
        let avgUsage = activeWeeks.isEmpty ? 0 : activeWeeks.map(\.usageRatio).reduce(0, +) / Double(activeWeeks.count)
        let peakWeek = weeks.max { $0.usageRatio < $1.usageRatio }
        let maxBar = max(1.0, weeks.map(\.usageRatio).max() ?? 1.0)
        let measuredHours = lifetime.measuredSeconds / 3600.0
        let avgDb = lifetime.avgDb

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(L10n.text("听力健康"), systemImage: "ear.and.waveform")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                Spacer()
                Text(currentUsage, format: .percent.precision(.fractionLength(0)))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(statusColor(for: currentUsage))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(for: currentUsage).opacity(0.15), in: Capsule())
            }

            Text(L10n.text("参考世界卫生组织（WHO）每周声暴露剂量模型：80 dB(A) 基准每周 40 小时，每升高 3 dB(A) 推荐上限减半。"))
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)

            ListeningMetrics(values: [
                (L10n.text("本周用量"), currentUsage.formatted(.percent.precision(.fractionLength(0)))),
                (L10n.text("8 周平均"), avgUsage.formatted(.percent.precision(.fractionLength(0)))),
                (L10n.text("最高一周"), peakWeek.map { $0.usageRatio.formatted(.percent.precision(.fractionLength(0))) } ?? "0%")
            ])

            // 近 8 周 WHO 用量走势柱状图
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.text("近 8 周 WHO 参考用量走势"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(weeks) { week in
                        let normalized = min(1.0, week.usageRatio / maxBar)
                        let color = statusColor(for: week.usageRatio)
                        VStack(spacing: 4) {
                            Text(week.usageRatio > 0 ? "\(Int((week.usageRatio * 100).rounded()))%" : "—")
                                .font(.system(size: 9, weight: .semibold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.secondary)
                                .lineLimit(1)
                            Capsule()
                                .fill(ListeningTheme.border.opacity(0.20))
                                .overlay(alignment: .bottom) {
                                    Capsule()
                                        .fill(color)
                                        .frame(height: max(week.usageRatio > 0 ? 6 : 2, 62 * CGFloat(normalized)))
                                }
                                .frame(height: 62)
                            Text(week.label)
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }

            // 护耳建议条
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: currentUsage >= 0.85 ? "exclamationmark.shield.fill" : "checkmark.shield.fill")
                    .foregroundStyle(statusColor(for: currentUsage))
                Text(adviceText(usage: currentUsage, avgDb: avgDb))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.text)
            }
            .padding(10)
            .background(statusColor(for: currentUsage).opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            // 保持当前音量 vs 调低 3 dB 高频听力变化估算（有效音量样本 >= 3 小时时展示）
            if measuredHours >= 3 && avgDb >= 50 {
                Divider()
                threeDecibelComparison(avgDb: avgDb)
            }
        }
        .listeningPanel()
    }

    private func threeDecibelComparison(avgDb: Double) -> some View {
        let lowerDb = max(45.0, avgDb - 3.0)
        let currentBudget = 40.0 * pow(2.0, (80.0 - avgDb) / 3.0)
        let loweredBudget = 40.0 * pow(2.0, (80.0 - lowerDb) / 3.0)
        // 基于 ISO 1999 4kHz 长期高频听阈偏移简化趋势估算（仅作护耳科普参考，不构成医疗诊断）
        let currentShift = estimatedHighFreqShiftDb(db: avgDb)
        let loweredShift = estimatedHighFreqShiftDb(db: lowerDb)

        return VStack(alignment: .leading, spacing: 10) {
            Label(L10n.text("保持当前音量 vs 调低 3 dB"), systemImage: "dial.low.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.blue)

            HStack(spacing: 10) {
                scenarioBox(
                    title: L10n.format("当前 %.0f dB(A)", avgDb),
                    budget: formatBudget(currentBudget),
                    shiftText: L10n.format("高频偏移估算 +%.1f dB", currentShift),
                    tint: avgDb >= 80 ? ListeningTheme.rose : ListeningTheme.amber
                )
                scenarioBox(
                    title: L10n.format("调低至 %.0f dB(A)", lowerDb),
                    budget: formatBudget(loweredBudget),
                    shiftText: L10n.format("高频偏移估算 +%.1f dB", loweredShift),
                    tint: ListeningTheme.mint
                )
            }

            Text(L10n.text("仅调低 3 dB 即可让声能量减半、每周安全聆听上限翻倍；估算值仅用于日常护耳参考，非医疗诊断。"))
                .font(.caption2)
                .foregroundStyle(ListeningTheme.secondary)
        }
    }

    private func scenarioBox(title: String, budget: String, shiftText: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
            Text(L10n.format("安全预算 %@", budget))
                .font(.caption2.weight(.semibold).monospacedDigit())
            Text(shiftText)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(ListeningTheme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func computeLast8Weeks() -> [WeekBucket] {
        let cal = engine.calendar
        let today = cal.startOfDay(for: anchor)
        return (0..<8).reversed().enumerated().map { idx, weeksAgo in
            let endDay = cal.date(byAdding: .day, value: -(weeksAgo * 7), to: today) ?? today
            var totalSec = 0.0
            var totalEnergy = 0.0
            var measuredSec = 0.0
            for offset in 0..<7 {
                guard let date = cal.date(byAdding: .day, value: -offset, to: endDay) else { continue }
                let key = engine.dayKey(date)
                totalSec += lifetime.library.dailyTotals[key, default: 0]
                if let e = lifetime.library.dailyEnergy[key], let m = lifetime.library.dailyMeasuredSeconds[key], m > 0 {
                    totalEnergy += e
                    measuredSec += m
                }
            }
            let hours = totalSec / 3600.0
            let db: Double? = measuredSec > 0 ? 10 * log10(totalEnergy / measuredSec) : nil
            let effectiveDb = db ?? 65.0
            let budget = 40.0 * pow(2.0, (80.0 - effectiveDb) / 3.0)
            let usage = totalSec > 0 ? min(3.0, hours / max(0.25, budget)) : 0
            let label = weeksAgo == 0 ? L10n.text("本周") : "W-\(weeksAgo)"
            return WeekBucket(id: idx, label: label, usageRatio: usage, hours: hours, avgDb: db)
        }
    }

    private func statusColor(for usage: Double) -> Color {
        if usage >= 1.0 { return ListeningTheme.rose }
        if usage >= 0.70 { return ListeningTheme.amber }
        return ListeningTheme.mint
    }

    private func adviceText(usage: Double, avgDb: Double) -> String {
        if usage >= 1.0 {
            return L10n.text("本周已达到或超出 WHO 推荐声暴露上限，建议将音量调低 3–6 dB 并适当让双耳休息。")
        }
        if usage >= 0.70 || avgDb >= 80 {
            return L10n.text("声暴露负荷偏高，建议在嘈杂环境开启主动降噪以降低所需音量。")
        }
        return L10n.text("近期聆听音量与时长处于温和安全区间，继续保持良好护耳习惯。")
    }

    private func formatBudget(_ hours: Double) -> String {
        hours >= 168 ? L10n.text("极低风险") : String(format: "%.1f h/周", hours)
    }

    private func estimatedHighFreqShiftDb(db: Double) -> Double {
        guard db > 70 else { return 0.2 }
        return min(18.0, pow((db - 70.0) / 10.0, 1.8) * 2.4 + 0.3)
    }
}

/// 统计页可选「降噪与环境音量评估」卡片（可在设置中显隐，无数据时给出清晰提示）。
struct NoiseReductionAssessmentCard: View {
    let current: DeviceStats

    var body: some View {
        let measured = current.measuredSeconds
        let quietShare = measured > 0 ? (current.library.volumeBuckets.prefix(2).map(\.seconds).reduce(0, +) / measured) : 0
        let loudShare = measured > 0 ? current.ge80Seconds / measured : 0

        VStack(alignment: .leading, spacing: 10) {
            Label(L10n.text("降噪与音量余量"), systemImage: "waveform.badge.minus")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.blue)

            if measured < 60 {
                ListeningEmptyState(
                    title: L10n.text("暂无有效音量采样数据"),
                    symbol: "ear.trianglebadge.exclamationmark",
                    detail: L10n.text("佩戴支持 Apple 音频暴露测量的耳机并开启主动降噪后，这里将展示采样覆盖时长与温和音量占比。")
                )
            } else {
                ListeningMetrics(values: [
                    (L10n.text("有效音量覆盖"), Fmt.hm(measured)),
                    (L10n.text("温和区间 (<70 dB)"), quietShare.formatted(.percent.precision(.fractionLength(0)))),
                    (L10n.text("高音量区间 (≥80 dB)"), loudShare.formatted(.percent.precision(.fractionLength(0))))
                ])
                Text(loudShare > 0.20
                     ? L10n.text("高音量占比偏高，开启主动降噪或贴合耳塞通常可帮助降低 5–10 dB 聆听音量。")
                     : L10n.text("绝大多数聆听保持在舒适声压区间，降噪或安静环境发挥了良好保护作用。"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
    }
}
