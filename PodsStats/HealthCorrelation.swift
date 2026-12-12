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
    @State private var status: String?
    @State private var cloudInsights: CloudListeningInsights?
    @State private var cloudStatus: String?
    @State private var loadingCloud = false
    @State private var loading = false
    @State private var periodDays = 30

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(L10n.text("将聆听与已授权的健康数据按天对齐，所有分析在此设备完成。"))
                    .font(.subheadline)
                    .foregroundStyle(ListeningTheme.secondary)
                Picker(L10n.text("健康记录读取范围"), selection: $periodDays) {
                    Text(L10n.text("近 7 天")).tag(7)
                    Text(L10n.text("近 30 天")).tag(30)
                    Text(L10n.text("近 90 天")).tag(90)
                }
                .listeningSegmentedPicker()
                .disabled(loading)
                .onChange(of: periodDays) { _ in
                    snapshot = nil
                    status = nil
                }
                Button {
                    Task { await load() }
                } label: {
                    Label(L10n.text(loading ? "正在读取健康数据…" : "读取健康数据"), systemImage: "heart.text.square")
                }
                .buttonStyle(.borderedProminent)
                .disabled(loading || listening == nil)
                if let snapshot {
                    overview(snapshot)
                    correlation(snapshot)
                    sourceInfo(snapshot)
                } else if let status {
                    Text(status).foregroundStyle(ListeningTheme.secondary)
                } else if listening == nil {
                    Text(L10n.text("请先读取聆听记录。")).foregroundStyle(ListeningTheme.secondary)
                }
                cloudOverview
            }
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .navigationTitle(L10n.text("健康关联分析"))
    }

    @ViewBuilder
    private var cloudOverview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("云端公开汇总")).font(.headline)
            Text(L10n.text("样本来自自愿参榜的用户，榜单按 UTC 划分。"))
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
            if let cloudInsights {
                ForEach(["week", "month", "year"], id: \.self) { key in
                    if let value = cloudInsights.periods[key] {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(cloudTitle(key, period: value.period))
                                .font(.subheadline.weight(.semibold))
                            LabeledContent(L10n.text("参与人数"),
                                           value: value.participants.formatted(.number.locale(L10n.locale)))
                            if let listening, let seconds = cloudInsights.localSeconds(for: key, in: listening) {
                                LabeledContent(L10n.text("本机已读取的聆听时长"),
                                               value: Fmt.hm((seconds / 60).rounded(.down) * 60))
                            }
                            if let average = value.averageMinutes, let median = value.medianMinutes,
                               let p90 = value.p90Minutes {
                                LabeledContent(L10n.text("平均聆听"), value: Fmt.hm(average * 60))
                                LabeledContent(L10n.text("中位数"), value: Fmt.hm(median * 60))
                                LabeledContent(L10n.text("第 90 百分位"), value: Fmt.hm(Double(p90) * 60))
                            } else {
                                Text(L10n.text("有至少 10 人参榜时显示群体统计。"))
                                    .font(.caption)
                                    .foregroundStyle(ListeningTheme.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            } else if let cloudStatus {
                Text(cloudStatus).font(.caption).foregroundStyle(ListeningTheme.secondary)
            }
            if loadingCloud {
                ProgressView(L10n.text("正在读取云端公开汇总…"))
            } else {
                Button { Task { await loadCloud() } } label: {
                    Label(L10n.text("读取云端公开汇总"), systemImage: "chart.bar.xaxis")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func cloudTitle(_ key: String, period: String) -> String {
        let title: String
        switch key {
        case "week": title = L10n.text("周榜")
        case "month": title = L10n.text("月榜")
        default: title = L10n.text("年榜")
        }
        return "\(title) · \(period)"
    }

    @ViewBuilder
    private func overview(_ value: HealthCorrelationSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("本地聚合")).font(.headline)
            Text("\(Fmt.date(value.periodStart)) – \(Fmt.date(value.periodEnd))")
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
            LabeledContent(L10n.text("分析天数"), value: value.days.count.formatted(.number.locale(L10n.locale)))
            LabeledContent(L10n.text("有聆听的天数"), value: value.listeningDays.formatted(.number.locale(L10n.locale)))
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
    private func correlation(_ value: HealthCorrelationSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("关联趋势")).font(.headline)
            metricCorrelation(L10n.text("步数"), value.association { $0.steps })
            metricCorrelation(L10n.text("运动时间"), value.association { $0.exerciseMinutes })
            metricCorrelation(L10n.text("睡眠"), value.association { $0.sleepHours })
            metricCorrelation(L10n.text("静息心率"), value.association { $0.restingHeartRate })
            metricCorrelation(L10n.text("心率变异性"), value.association { $0.heartRateVariability })
            Text(L10n.text("关联值只表示同一期间的统计关系，不代表因果或医疗结论。"))
                .font(.caption)
                .foregroundStyle(ListeningTheme.secondary)
        }
    }

    @ViewBuilder
    private func metricCorrelation(_ title: String, _ result: (coefficient: Double?, count: Int)) -> some View {
        let coefficient = result.coefficient?.formatted(.number.locale(L10n.locale).precision(.fractionLength(2)))
            ?? L10n.text("数据不足")
        LabeledContent(title, value: "\(coefficient) · \(L10n.format("%lld 天", Int64(result.count)))")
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
            snapshot = try await HealthCorrelationReader().fetch(
                from: rangeStart, to: end, listeningByDay: byDay,
                listeningSources: Array(listening.library.sourceTotals.keys))
            status = nil
        } catch {
            snapshot = nil
            status = error.localizedDescription
        }
    }

    private func loadCloud() async {
        loadingCloud = true
        defer { loadingCloud = false }
        cloudStatus = nil
        do {
            cloudInsights = try await CloudListeningInsights.fetch()
        } catch {
            cloudInsights = nil
            cloudStatus = L10n.text("云端公开汇总暂时不可用。")
        }
    }
}
