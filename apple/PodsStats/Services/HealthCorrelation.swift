// HealthKit 步数、睡眠、运动、静息心率与 HRV 只读交叉拉取服务。

import Foundation
import HealthKit
import SwiftUI

struct HealthCorrelationSnapshot {
    struct Day: Identifiable {
        let date: Date
        let listeningSeconds: Double?
        let steps: Double?
        let exerciseMinutes: Double?
        let sleepHours: Double?
        let restingHeartRate: Double?
        let heartRateVariability: Double?

        var id: Date { date }
    }

    let days: [Day]
    let sourceNames: [String]
    let periodStart: Date
    let periodEnd: Date

    var listeningDays: Int { days.filter { ($0.listeningSeconds ?? 0) > 0 }.count }
    var averageSteps: Double? { average(\.steps) }
    var averageExerciseMinutes: Double? { average(\.exerciseMinutes) }
    var averageSleepHours: Double? { average(\.sleepHours) }
    var averageRestingHeartRate: Double? { average(\.restingHeartRate) }
    var averageHeartRateVariability: Double? { average(\.heartRateVariability) }

    private func average(_ value: (Day) -> Double?) -> Double? {
        let values = days.compactMap(value)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    func association(for value: (Day) -> Double?) -> (coefficient: Double?, count: Int) {
        let pairs = days.compactMap { day -> (Double, Double)? in
            guard let listening = day.listeningSeconds, listening.isFinite,
                  let metric = value(day), metric.isFinite else { return nil }
            return (listening / 60, metric)
        }
        guard pairs.count >= 3 else { return (nil, pairs.count) }
        let xMean = pairs.map(\.0).reduce(0, +) / Double(pairs.count)
        let yMean = pairs.map(\.1).reduce(0, +) / Double(pairs.count)
        let numerator = pairs.reduce(0) { $0 + ($1.0 - xMean) * ($1.1 - yMean) }
        let xVariance = pairs.reduce(0) { $0 + pow($1.0 - xMean, 2) }
        let yVariance = pairs.reduce(0) { $0 + pow($1.1 - yMean, 2) }
        let denominator = sqrt(xVariance * yVariance)
        guard denominator > 0 else { return (nil, pairs.count) }
        return (min(1, max(-1, numerator / denominator)), pairs.count)
    }
}

final class HealthCorrelationReader {
    enum ReadError: LocalizedError {
        case unavailable
        case noData

        var errorDescription: String? {
            switch self {
            case .unavailable: return L10n.text("此设备暂不支持健康数据分析。")
            case .noData: return L10n.text("所选期间没有可用的其他健康数据。")
            }
        }
    }

    private let store = HKHealthStore()
    private let calendar = StatsEngine().calendar

    private static let quantityTypes: [(HKQuantityType, HKStatisticsOptions, HKUnit)] = {
        let quantities: [(HKQuantityTypeIdentifier, HKStatisticsOptions, HKUnit)] = [
            (.stepCount, .cumulativeSum, .count()),
            (.appleExerciseTime, .cumulativeSum, HKUnit.minute()),
            (.restingHeartRate, .discreteAverage, HKUnit.count().unitDivided(by: HKUnit.minute())),
            (.heartRateVariabilitySDNN, .discreteAverage, .secondUnit(with: HKMetricPrefix.milli))
        ]
        return quantities.compactMap { identifier, options, unit in
            HKQuantityType.quantityType(forIdentifier: identifier).map { ($0, options, unit) }
        }
    }()
    private static let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)

    /// 权限管理和实际查询共用同一组只读指标。
    static var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>(quantityTypes.map { $0.0 as HKObjectType })
        if let sleepType { types.insert(sleepType) }
        return types
    }

    func fetch(from start: Date, to end: Date, listeningByDay: [String: Double],
               listeningSources: [String] = []) async throws -> HealthCorrelationSnapshot {
        guard HKHealthStore.isHealthDataAvailable() else { throw ReadError.unavailable }
        guard end > start else { throw ReadError.noData }
        try await store.requestAuthorization(toShare: [], read: Self.readTypes)

        var daily: [String: [String: Double]] = [:]
        var sourceNames = Set<String>()
        sourceNames.formUnion(listeningSources.filter { !$0.isEmpty })
        var firstError: Error?
        var successfulQueries = 0
        for (type, options, unit) in Self.quantityTypes {
            do {
                let values = try await dailyValues(type: type, options: options, unit: unit, from: start, to: end)
                successfulQueries += 1
                for (key, value) in values { daily[key, default: [:]][type.identifier] = value }
            } catch {
                if firstError == nil { firstError = error }
            }
        }
        if let sleepType = Self.sleepType {
            do {
                let sleep = try await sleepValues(type: sleepType, from: start, to: end)
                successfulQueries += 1
                for (key, value) in sleep.values {
                    daily[key, default: [:]][HKCategoryTypeIdentifier.sleepAnalysis.rawValue] = value
                }
                sourceNames.formUnion(sleep.sources)
            } catch {
                if firstError == nil { firstError = error }
            }
        }
        if successfulQueries == 0, let firstError { throw firstError }
        guard !daily.isEmpty else { throw ReadError.noData }

        let first = calendar.startOfDay(for: start)
        let last = calendar.startOfDay(for: end.addingTimeInterval(-0.001))
        var days: [HealthCorrelationSnapshot.Day] = []
        var cursor = first
        while cursor <= last {
            let key = Self.dayKey(cursor, calendar: calendar)
            let values = daily[key, default: [:]]
            let listening = listeningByDay[key]
            let day = HealthCorrelationSnapshot.Day(
                date: cursor,
                listeningSeconds: listening,
                steps: values[HKQuantityTypeIdentifier.stepCount.rawValue],
                exerciseMinutes: values[HKQuantityTypeIdentifier.appleExerciseTime.rawValue],
                sleepHours: values[HKCategoryTypeIdentifier.sleepAnalysis.rawValue].map { $0 / 3_600 },
                restingHeartRate: values[HKQuantityTypeIdentifier.restingHeartRate.rawValue],
                heartRateVariability: values[HKQuantityTypeIdentifier.heartRateVariabilitySDNN.rawValue]
            )
            days.append(day)
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor) ?? last.addingTimeInterval(1)
        }
        return HealthCorrelationSnapshot(days: days, sourceNames: sourceNames.sorted(),
                                         periodStart: start, periodEnd: end)
    }

    private func dailyValues(type: HKQuantityType, options: HKStatisticsOptions, unit: HKUnit,
                             from start: Date, to end: Date) async throws -> [String: Double] {
        try await withCheckedThrowingContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
            let anchor = calendar.startOfDay(for: start)
            let query = HKStatisticsCollectionQuery(quantityType: type, quantitySamplePredicate: predicate,
                                                    options: options, anchorDate: anchor,
                                                    intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { [calendar] _, collection, error in
                if let error { continuation.resume(throwing: error); return }
                var result: [String: Double] = [:]
                collection?.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let value = options.contains(.cumulativeSum)
                        ? statistics.sumQuantity()?.doubleValue(for: unit)
                        : statistics.averageQuantity()?.doubleValue(for: unit)
                    if let value, value.isFinite {
                        result[Self.dayKey(calendar.startOfDay(for: statistics.startDate), calendar: calendar)] = value
                    }
                }
                continuation.resume(returning: result)
            }
            store.execute(query)
        }
    }

    private func sleepValues(type: HKCategoryType, from start: Date, to end: Date) async throws
        -> (values: [String: Double], sources: Set<String>) {
        try await withCheckedThrowingContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit,
                                      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]) {
                [calendar] _, samples, error in
                if let error { continuation.resume(throwing: error); return }
                var values: [String: Double] = [:]
                var sources = Set<String>()
                var countedThrough = start
                for sample in samples ?? [] {
                    guard let category = sample as? HKCategorySample,
                          category.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue ||
                          category.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue ||
                          category.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue ||
                          category.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue else { continue }
                    let sampleEnd = min(end, category.endDate)
                    guard min(end, category.endDate) > max(start, category.startDate) else { continue }
                    let source = category.device?.name ?? category.sourceRevision.source.name
                    if !source.isEmpty { sources.insert(source) }
                    // 按开始时间排序后，每条记录只计入尚未覆盖的睡眠区间。
                    var cursor = max(countedThrough, category.startDate)
                    while cursor < sampleEnd {
                        guard let interval = calendar.dateInterval(of: .day, for: cursor) else { break }
                        let stop = min(sampleEnd, interval.end)
                        values[Self.dayKey(calendar.startOfDay(for: cursor), calendar: calendar), default: 0] += stop.timeIntervalSince(cursor)
                        cursor = stop
                    }
                    countedThrough = max(countedThrough, sampleEnd)
                }
                continuation.resume(returning: (values, sources))
            }
            store.execute(query)
        }
    }

    private static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let values = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04ld-%02ld-%02ld", values.year ?? 0, values.month ?? 0, values.day ?? 0)
    }
}

struct HealthCorrelationView: View {
    let listening: DeviceStats?
    @State private var snapshot: HealthCorrelationSnapshot?
    @State private var report: HealthCorrelationReport?
    @State private var status: String?
    @State private var loading = false
    @State private var hasAnalyzed = false
    @State private var periodDays = 30

    var body: some View {
        ListeningPage {
            Text(L10n.text("将聆听与已授权的健康数据按天对齐，所有分析在此设备完成。"))
                .font(.subheadline)
                .foregroundStyle(ListeningTheme.secondary)
            VStack(alignment: .leading, spacing: 14) {
                Picker(L10n.text("健康记录读取范围"), selection: $periodDays) {
                    Text(L10n.text("近 7 天")).tag(7)
                    Text(L10n.text("近 30 天")).tag(30)
                    Text(L10n.text("近 90 天")).tag(90)
                }
                .listeningSegmentedPicker()
                .disabled(loading)
                .onChange(of: periodDays) { _ in
                    if hasAnalyzed {
                        Task { await load() }
                    } else {
                        snapshot = nil
                        report = nil
                        status = nil
                    }
                }
                Button {
                    Task { await load() }
                } label: {
                    Label(
                        loading ? L10n.text("正在分析健康数据…") : (snapshot == nil ? L10n.text("开始健康关联分析") : L10n.text("重新分析")),
                        systemImage: "heart.text.square"
                    )
                    .frame(maxWidth: .infinity)
                }
                .listeningActionStyle(prominent: true)
                .tint(ListeningTheme.mint)
                .disabled(loading || listening == nil)
            }
            .listeningPanel()

            if let snapshot, let report {
                conclusionPanel(report).listeningPanel()
                correlation(report).listeningPanel()
                overview(snapshot, report: report).listeningPanel()
                sourceInfo(snapshot).listeningPanel()
            } else if let status {
                ListeningEmptyState(title: status, symbol: "heart.slash", tint: ListeningTheme.warning)
            } else if listening == nil {
                ListeningEmptyState(title: L10n.text("请先读取聆听记录。"), symbol: "headphones")
            }
        }
        .navigationTitle(L10n.text("健康关联分析"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .listeningBarBackground(for: .navigationBar)
    }

    @ViewBuilder
    private func conclusionPanel(_ report: HealthCorrelationReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label(L10n.text("分析结论"), systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(ListeningTheme.text)
                Spacer(minLength: 8)
                Text(report.confidenceLabel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(report.confidenceLow ? ListeningTheme.amber : ListeningTheme.mint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        (report.confidenceLow ? ListeningTheme.amber : ListeningTheme.mint).opacity(0.14),
                        in: Capsule()
                    )
            }

            Text(report.headline)
                .font(.title3.weight(.semibold))
                .foregroundStyle(ListeningTheme.text)
                .fixedSize(horizontal: false, vertical: true)

            Text(report.summary)
                .font(.subheadline)
                .foregroundStyle(ListeningTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !report.highlights.isEmpty {
                ListeningSettingsDivider()
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.text("重点发现与建议"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ListeningTheme.text)
                    ForEach(report.highlights) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: item.symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(item.tint)
                                .frame(width: 24, height: 24)
                                .background(item.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
                                .accessibilityHidden(true)
                            Text(item.text)
                                .font(.footnote)
                                .foregroundStyle(ListeningTheme.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            Text(L10n.text("关联值只表示同一期间的统计关系，不代表因果或医疗结论。"))
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
        }
    }

    @ViewBuilder
    private func overview(_ value: HealthCorrelationSnapshot, report: HealthCorrelationReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("本地聚合")).font(.headline)
            Text("\(Fmt.date(value.periodStart)) – \(Fmt.date(value.periodEnd))")
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
            LabeledContent(L10n.text("分析天数"), value: value.days.count.formatted(.number.locale(L10n.locale)))
            LabeledContent(L10n.text("有聆听的天数"), value: value.listeningDays.formatted(.number.locale(L10n.locale)))
            if let avgListening = report.averageListeningMinutes {
                LabeledContent(L10n.text("聆听日均时长"), value: Fmt.hm(avgListening * 60))
            }
            if let steps = value.averageSteps {
                LabeledContent(L10n.text("日均步数"), value: steps.formatted(.number.locale(L10n.locale).precision(.fractionLength(0))))
            }
            if let exercise = value.averageExerciseMinutes {
                LabeledContent(L10n.text("日均运动"), value: "\(exercise.formatted(.number.locale(L10n.locale).precision(.fractionLength(0)))) min")
            }
            if let sleep = value.averageSleepHours {
                LabeledContent(L10n.text("日均睡眠"), value: "\(sleep.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))) h")
            }
            if let heartRate = value.averageRestingHeartRate {
                LabeledContent(L10n.text("平均静息心率"), value: "\(heartRate.formatted(.number.locale(L10n.locale).precision(.fractionLength(0)))) BPM")
            }
            if let variability = value.averageHeartRateVariability {
                LabeledContent(L10n.text("心率变异性"),
                               value: "\(variability.formatted(.number.locale(L10n.locale).precision(.fractionLength(1)))) ms")
            }
        }
    }

    @ViewBuilder
    private func correlation(_ report: HealthCorrelationReport) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("各项指标关联解读")).font(.headline)
            ForEach(Array(report.findings.enumerated()), id: \.element.id) { index, finding in
                if index > 0 { ListeningSettingsDivider() }
                metricFindingRow(finding)
            }
        }
    }

    @ViewBuilder
    private func metricFindingRow(_ finding: HealthMetricFinding) -> some View {
        let coeffText = finding.coefficient.map { "r = \(HealthCorrelationAnalyzer.formatSignedCoefficient($0))" }
            ?? L10n.text("数据不足")
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Image(systemName: finding.kind.symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(finding.kind.tint)
                    .frame(width: 22, height: 22)
                    .background(finding.kind.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                    .accessibilityHidden(true)
                Text(finding.kind.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ListeningTheme.text)
                Text(finding.strength.badgeText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(finding.strength.badgeTint)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(finding.strength.badgeTint.opacity(0.14), in: Capsule())
                Spacer(minLength: 6)
                Text("\(coeffText) · \(L10n.format("%lld 天", Int64(finding.count)))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(ListeningTheme.secondary)
            }

            if let coefficient = finding.coefficient {
                CorrelationGaugeBar(value: coefficient, tint: finding.strength.badgeTint)
            }

            if let comparison = finding.comparison {
                Text(comparison.summaryLine(for: finding.kind))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(ListeningTheme.text)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(ListeningTheme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 8))
            }

            Text(finding.interpretation)
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func sourceInfo(_ value: HealthCorrelationSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.text("数据来源")).font(.headline)
            Text(value.sourceNames.isEmpty
                 ? L10n.text("健康 App 尚未提供可识别的来源设备。")
                 : value.sourceNames.joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(ListeningTheme.secondary)
            Text(L10n.text("iPhone 与 Apple Watch 已同步到本机的 HealthKit 数据会合并分析。原始数据不会上传到排行榜或网页服务。"))
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
        }
    }

    private func load() async {
        guard !loading, let listening, let start = listening.first, let end = listening.last else {
            status = L10n.text("请先读取聆听记录。")
            return
        }
        loading = true
        defer { loading = false }
        let engine = StatsEngine()
        let from = engine.calendar.date(byAdding: .day, value: 1 - periodDays, to: engine.calendar.startOfDay(for: end)) ?? start
        let rangeStart = max(from, engine.calendar.startOfDay(for: start))
        let byDay = listening.library.dailyTotals
        do {
            let fetched = try await HealthCorrelationReader().fetch(
                from: rangeStart, to: end, listeningByDay: byDay,
                listeningSources: Array(listening.library.sourceTotals.keys))
            snapshot = fetched
            report = HealthCorrelationAnalyzer.analyze(snapshot: fetched, listening: listening)
            hasAnalyzed = true
            status = nil
        } catch {
            snapshot = nil
            report = nil
            status = error.localizedDescription
        }
    }
}

/// 双向相关系数进度条（中心为 0，负相关向左延展，正相关向右延展）。
private struct CorrelationGaugeBar: View {
    let value: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let clamped = min(1, max(-1, value))
            let half = width / 2
            let fillWidth = max(4, half * abs(clamped))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ListeningTheme.border.opacity(0.45))
                Rectangle()
                    .fill(ListeningTheme.secondary.opacity(0.45))
                    .frame(width: 1)
                    .offset(x: half - 0.5)
                Capsule()
                    .fill(tint)
                    .frame(width: fillWidth)
                    .offset(x: clamped >= 0 ? half : half - fillWidth)
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
