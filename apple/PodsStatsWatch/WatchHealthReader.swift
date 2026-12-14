// watchOS 本地只读 HealthKit 耳机音频暴露增量读取器（与 iPhone 同步摘要互补）。

import Foundation
import HealthKit
import WidgetKit

@MainActor
final class WatchHealthReader: ObservableObject {
    static let shared = WatchHealthReader()

    @Published private(set) var localSnapshot: ListeningSnapshot?
    @Published private(set) var isReading = false
    @Published private(set) var statusMessage: String?

    private let store = HKHealthStore()
    private var anchor: HKQueryAnchor?
    private var cachedSamples: [UUID: SampleRecord] = [:]

    private struct SampleRecord {
        let start: Date
        let end: Date
        let db: Double
        let deviceName: String
    }

    private init() {}

    /// 增量读取最近 30 天手表本地只读 HealthKit 耳机音量记录并生成摘要，绝不写入任何数据。
    func refresh(language: String) async {
        guard !isReading else { return }
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKQuantityType.quantityType(forIdentifier: .headphoneAudioExposure) else {
            statusMessage = L10n.text("当前设备不支持健康数据", language: language)
            return
        }
        isReading = true
        defer { isReading = false }

        do {
            try await store.requestAuthorization(toShare: [], read: [type])
            let cal = Calendar.current
            let now = Date()
            let start = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: now)) ?? now
            let predicate = HKQuery.predicateForSamples(withStart: start, end: nil, options: [])

            let (added, deleted, nextAnchor) = try await fetchIncremental(type: type, predicate: predicate, anchor: anchor)
            anchor = nextAnchor
            for (id, row) in added { cachedSamples[id] = row }
            for id in deleted { cachedSamples[id] = nil }

            let built = buildSnapshot(from: Array(cachedSamples.values), now: now, language: language)
            localSnapshot = built
            statusMessage = L10n.text("已读取手表健康记录", language: language)
            if let built, ListeningSnapshot.load() == nil {
                try? built.save()
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            statusMessage = L10n.text("读取手表健康记录失败", language: language)
        }
    }

    private func fetchIncremental(type: HKQuantityType, predicate: NSPredicate?,
                                  anchor: HKQueryAnchor?) async throws -> ([(UUID, SampleRecord)], [UUID], HKQueryAnchor?) {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKAnchoredObjectQuery(type: type, predicate: predicate, anchor: anchor, limit: 2500) {
                _, samples, deleted, next, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let unit = HKUnit.decibelAWeightedSoundPressureLevel()
                let rows: [(UUID, SampleRecord)] = (samples as? [HKQuantitySample] ?? []).compactMap { s in
                    guard s.endDate > s.startDate else { return nil }
                    let db = s.quantity.doubleValue(for: unit)
                    let name = s.device?.name ?? s.device?.model ?? "Headphones"
                    return (s.uuid, SampleRecord(start: s.startDate, end: s.endDate, db: db, deviceName: name))
                }
                let removed = (deleted ?? []).map(\.uuid)
                continuation.resume(returning: (rows, removed, next))
            }
            store.execute(query)
        }
    }

    private func buildSnapshot(from samples: [SampleRecord], now: Date, language: String) -> ListeningSnapshot? {
        guard !samples.isEmpty else { return nil }
        let cal = Calendar(identifier: .gregorian)
        let todayStart = cal.startOfDay(for: now)

        var todaySeconds = 0.0
        var hourly = Array(repeating: 0.0, count: 24)
        var weekDaily = Array(repeating: 0.0, count: 7)
        var weekEnergy = Array(repeating: 0.0, count: 7)
        var weekMeasured = Array(repeating: 0.0, count: 7)
        var totalSeconds = 0.0
        var totalEnergy = 0.0
        var deviceToday: [String: Double] = [:]
        var deviceWeek: [String: [Double]] = [:]
        var deviceMonth: [String: Double] = [:]

        for s in samples {
            let dur = s.end.timeIntervalSince(s.start)
            guard dur > 0 else { continue }
            let weight = pow(10.0, s.db / 10.0)
            totalSeconds += dur
            totalEnergy += dur * weight
            deviceMonth[s.deviceName, default: 0] += dur

            let dayStart = cal.startOfDay(for: s.start)
            let dayDelta = cal.dateComponents([.day], from: dayStart, to: todayStart).day ?? 99
            if dayDelta == 0 {
                todaySeconds += dur
                let hr = cal.component(.hour, from: s.start)
                if (0..<24).contains(hr) { hourly[hr] += dur }
                deviceToday[s.deviceName, default: 0] += dur
            }
            if (0..<7).contains(dayDelta) {
                let idx = 6 - dayDelta
                weekDaily[idx] += dur
                weekEnergy[idx] += dur * weight
                weekMeasured[idx] += dur
                var arr = deviceWeek[s.deviceName] ?? Array(repeating: 0.0, count: 7)
                arr[idx] += dur
                deviceWeek[s.deviceName] = arr
            }
        }

        let avgDb = totalSeconds > 0 ? 10.0 * log10(totalEnergy / totalSeconds) : nil
        let dailyDb: [Double] = (0..<7).map { i in
            weekMeasured[i] > 0 ? 10.0 * log10(weekEnergy[i] / weekMeasured[i]) : 0
        }
        let headphones: [ListeningSnapshot.Headphone] = deviceMonth
            .sorted { $0.value > $1.value }
            .prefix(ListeningSnapshot.watchHeadphoneLimit)
            .map { name, monthSec in
                ListeningSnapshot.Headphone(
                    id: "watch-\(name)",
                    name: name,
                    todaySeconds: deviceToday[name, default: 0],
                    totalSeconds: monthSec,
                    dailySeconds: deviceWeek[name],
                    monthSeconds: monthSec,
                    iconName: "headphones"
                )
            }

        var snap = ListeningSnapshot(
            day: todayStart,
            todaySeconds: todaySeconds,
            dailySeconds: weekDaily,
            hourlySeconds: hourly,
            totalSeconds: totalSeconds,
            sessions: max(1, samples.count / 6),
            language: language
        )
        snap.updatedAt = now
        snap.avgDb = avgDb
        snap.dailyAvgDb = dailyDb
        snap.monthSeconds = totalSeconds
        snap.headphones = headphones
        return snap
    }
}
