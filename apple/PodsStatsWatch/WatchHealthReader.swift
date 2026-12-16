// watchOS 本地只读 HealthKit 耳机音频暴露增量读取与精确统计引擎（与 iPhone 同步摘要互补）。

import Foundation
import HealthKit
import WidgetKit

@MainActor
final class WatchHealthReader: ObservableObject {
    static let shared = WatchHealthReader()
    static let localSnapshotFilename = "WatchLocalSnapshot.json"

    @Published private(set) var localSnapshot: ListeningSnapshot?
    @Published private(set) var isReading = false
    @Published private(set) var statusMessage: String?

    private let store = HKHealthStore()
    private var anchor: HKQueryAnchor?
    private var cachedSamples: [UUID: SampleRecord] = [:]

    private struct SampleRecord {
        let start: TimeInterval
        let end: TimeInterval
        let db: Double
        let name: String
        let mfr: String
        let model: String
        let lid: String
    }

    private struct Portion {
        let start: TimeInterval
        let end: TimeInterval
        let db: Double
        let deviceID: String
    }

    private struct DeviceIdentity: Hashable {
        let name: String
        let manufacturer: String
        let model: String
        let fallbackLocalID: String

        init(_ row: SampleRecord) {
            name = row.name
            manufacturer = row.mfr
            model = row.model
            fallbackLocalID = (row.name.isEmpty && row.mfr.isEmpty && row.model.isEmpty) ? row.lid : ""
        }

        var id: String {
            let parts = fallbackLocalID.isEmpty ? [name, manufacturer, model] : [name, manufacturer, model, fallbackLocalID]
            return parts.map { "\($0.utf8.count):\($0)" }.joined()
        }

        var title: String {
            if !name.isEmpty { return name }
            if !model.isEmpty { return model }
            return "Headphones"
        }
    }

    private final class QueryCancelBridge: @unchecked Sendable {
        private let lock = NSLock()
        private var query: HKQuery?
        private var continuation: CheckedContinuation<Page, Error>?
        private var cancelled = false

        func attach(query: HKQuery, continuation: CheckedContinuation<Page, Error>) -> Bool {
            lock.lock()
            if cancelled {
                lock.unlock()
                continuation.resume(throwing: CancellationError())
                return false
            }
            self.query = query
            self.continuation = continuation
            lock.unlock()
            return true
        }

        func finish(returning page: Page) {
            takeContinuation()?.resume(returning: page)
        }

        func finish(throwing error: Error) {
            takeContinuation()?.resume(throwing: error)
        }

        func cancel(on store: HKHealthStore) {
            lock.lock()
            cancelled = true
            let activeQuery = query
            let activeCont = continuation
            query = nil
            continuation = nil
            lock.unlock()
            if let activeQuery { store.stop(activeQuery) }
            activeCont?.resume(throwing: CancellationError())
        }

        private func takeContinuation() -> CheckedContinuation<Page, Error>? {
            lock.lock()
            defer { lock.unlock() }
            let cont = continuation
            continuation = nil
            query = nil
            return cont
        }
    }

    private struct Page {
        let added: [(UUID, SampleRecord)]
        let deleted: [UUID]
        let anchor: HKQueryAnchor?
    }

    private init() {
        localSnapshot = Self.loadLocalCache()
    }

    /// 连续分页只读拉取最近 30 天手表本地 HealthKit 耳机音频暴露记录，绝不写入任何数据。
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
            let cal = Calendar(identifier: .gregorian)
            let now = Date()
            let windowStart = cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: now)) ?? now
            let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: nil, options: [])

            // 连续分页拉取直至返回空页，避免超过单页 2500 条时出现统计残缺。
            var nextAnchor = anchor
            while true {
                try Task.checkCancellation()
                let page = try await fetchPage(type: type, predicate: predicate, anchor: nextAnchor)
                if page.added.isEmpty && page.deleted.isEmpty { break }
                nextAnchor = page.anchor
                for (id, row) in page.added { cachedSamples[id] = row }
                for id in page.deleted { cachedSamples[id] = nil }
            }
            anchor = nextAnchor

            // 淘汰已经滑出 30 天统计窗口的历史样本，防止内存与累计数据持续膨胀。
            let cutoff = windowStart.timeIntervalSince1970
            cachedSamples = cachedSamples.filter { $0.value.end > cutoff }

            guard let built = buildSnapshot(from: Array(cachedSamples.values), windowStart: windowStart, now: now, language: language) else {
                localSnapshot = nil
                Self.clearLocalCache()
                WatchSummarySync.shared.syncActiveWidgetSnapshot(watchLocal: nil, now: now)
                statusMessage = L10n.text("未读取到手表健康记录，请确认健康授权", language: language)
                return
            }

            localSnapshot = built
            Self.saveLocalCache(built)
            let savedToGroup = WatchSummarySync.shared.syncActiveWidgetSnapshot(watchLocal: built, now: now)
            statusMessage = savedToGroup
                ? L10n.text("已读取手表健康记录", language: language)
                : L10n.text("已读取记录，但共享表盘容器不可用", language: language)
        } catch is CancellationError {
            return
        } catch {
            statusMessage = L10n.text("读取手表健康记录失败", language: language)
        }
    }

    private func fetchPage(type: HKQuantityType, predicate: NSPredicate?, anchor: HKQueryAnchor?) async throws -> Page {
        let bridge = QueryCancelBridge()
        let activeStore = store
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let query = HKAnchoredObjectQuery(type: type, predicate: predicate, anchor: anchor, limit: 2500) {
                    _, samples, deleted, next, error in
                    if let error {
                        bridge.finish(throwing: error)
                        return
                    }
                    let unit = HKUnit.decibelAWeightedSoundPressureLevel()
                    let rows: [(UUID, SampleRecord)] = (samples as? [HKQuantitySample] ?? []).compactMap { s in
                        guard s.endDate > s.startDate else { return nil }
                        let db = s.quantity.doubleValue(for: unit)
                        guard db.isFinite, (0...180).contains(db) else { return nil }
                        return (s.uuid, SampleRecord(
                            start: s.startDate.timeIntervalSince1970,
                            end: s.endDate.timeIntervalSince1970,
                            db: (db * 10).rounded() / 10,
                            name: s.device?.name ?? "",
                            mfr: s.device?.manufacturer ?? "",
                            model: s.device?.model ?? "",
                            lid: s.device?.localIdentifier ?? ""
                        ))
                    }
                    bridge.finish(returning: Page(added: rows, deleted: (deleted ?? []).map(\.uuid), anchor: next))
                }
                if bridge.attach(query: query, continuation: continuation) {
                    activeStore.execute(query)
                }
            }
        } onCancel: {
            bridge.cancel(on: activeStore)
        }
    }

    private func buildSnapshot(from rawSamples: [SampleRecord], windowStart: Date, now: Date, language: String) -> ListeningSnapshot? {
        let lowerBound = windowStart.timeIntervalSince1970
        let upperBound = max(lowerBound, now.timeIntervalSince1970)
        let sorted = rawSamples
            .filter { $0.end > lowerBound && $0.start < upperBound && $0.end > $0.start }
            .sorted { ($0.start, $0.end, $0.lid, $0.db) < ($1.start, $1.end, $1.lid, $1.db) }
        guard !sorted.isEmpty else { return nil }

        // 与主统计引擎保持一致的设备身份合并规则（支持 localIdentifier 与名称/厂商/型号三元组区分同名设备）。
        var metadataByLID: [String: DeviceIdentity] = [:]
        for row in sorted where !row.lid.isEmpty {
            metadataByLID[row.lid] = DeviceIdentity(row)
        }
        func resolveIdentity(_ row: SampleRecord) -> DeviceIdentity {
            if !row.lid.isEmpty, let known = metadataByLID[row.lid] { return known }
            return DeviceIdentity(row)
        }

        let cal = Calendar(identifier: .gregorian)
        let todayStart = cal.startOfDay(for: now)
        let tomorrowStart = cal.date(byAdding: .day, value: 1, to: todayStart) ?? now
        let monthComps = cal.dateComponents([.year, .month], from: todayStart)
        let targetYear = monthComps.year ?? 2026
        let targetMonth = monthComps.month ?? 1
        let daysInMonth = cal.range(of: .day, in: .month, for: todayStart)?.count ?? 30

        // 1. 全局时间轴重叠去重，确保多设备/多来源重叠样本仅计一次。
        let combinedTimeline = unionTimeline(sorted, lower: lowerBound, upper: upperBound) { resolveIdentity($0).id }
        guard !combinedTimeline.isEmpty else { return nil }

        var todaySeconds = 0.0
        var todayEnergy = 0.0
        var todayMeasured = 0.0
        var hourly = Array(repeating: 0.0, count: 24)
        var weekDaily = Array(repeating: 0.0, count: 7)
        var weekEnergy = Array(repeating: 0.0, count: 7)
        var weekMeasured = Array(repeating: 0.0, count: 7)
        var monthDaily = Array(repeating: 0.0, count: daysInMonth)
        var total30dSeconds = 0.0
        var total30dEnergy = 0.0

        for piece in combinedTimeline {
            let weight = pow(10.0, piece.db / 10.0)
            let dur = piece.end - piece.start
            total30dSeconds += dur
            total30dEnergy += dur * weight
            // 按小时和自然日边界精确切分跨午夜与跨小时片段。
            splitByHourAndDay(piece: piece, calendar: cal) { date, segSeconds in
                let segDay = cal.startOfDay(for: date)
                let dayDelta = cal.dateComponents([.day], from: segDay, to: todayStart).day ?? 99
                if dayDelta == 0 {
                    todaySeconds += segSeconds
                    todayMeasured += segSeconds
                    todayEnergy += segSeconds * weight
                    let hr = cal.component(.hour, from: date)
                    if (0..<24).contains(hr) { hourly[hr] += segSeconds }
                }
                if (0..<7).contains(dayDelta) {
                    let idx = 6 - dayDelta
                    weekDaily[idx] += segSeconds
                    weekMeasured[idx] += segSeconds
                    weekEnergy[idx] += segSeconds * weight
                }
                let dc = cal.dateComponents([.year, .month, .day], from: date)
                if dc.year == targetYear && dc.month == targetMonth, let dom = dc.day, (1...daysInMonth).contains(dom) {
                    monthDaily[dom - 1] += segSeconds
                }
            }
        }

        // 仅统计落在今日的真实佩戴会话数（间隔 > 180s 或切换设备拆分，今日无佩戴严格为 0）。
        let todaySessions = countTodaySessions(
            timeline: combinedTimeline,
            todayStart: todayStart.timeIntervalSince1970,
            tomorrowStart: tomorrowStart.timeIntervalSince1970
        )

        // 2. 分设备独立时间轴去重与切分。
        var groupedIndices: [DeviceIdentity: [Int]] = [:]
        for idx in sorted.indices {
            groupedIndices[resolveIdentity(sorted[idx]), default: []].append(idx)
        }
        var allDeviceStats: [ListeningSnapshot.Headphone] = []
        allDeviceStats.reserveCapacity(groupedIndices.count)
        for (identity, indices) in groupedIndices {
            let rows = indices.map { sorted[$0] }
            let timeline = unionTimeline(rows, lower: lowerBound, upper: upperBound) { _ in identity.id }
            var devToday = 0.0
            var devWeek = Array(repeating: 0.0, count: 7)
            var devMonth = 0.0
            var dev30d = 0.0
            for piece in timeline {
                dev30d += piece.end - piece.start
                splitByHourAndDay(piece: piece, calendar: cal) { date, segSeconds in
                    let segDay = cal.startOfDay(for: date)
                    let dayDelta = cal.dateComponents([.day], from: segDay, to: todayStart).day ?? 99
                    if dayDelta == 0 { devToday += segSeconds }
                    if (0..<7).contains(dayDelta) { devWeek[6 - dayDelta] += segSeconds }
                    let dc = cal.dateComponents([.year, .month], from: date)
                    if dc.year == targetYear && dc.month == targetMonth { devMonth += segSeconds }
                }
            }
            allDeviceStats.append(ListeningSnapshot.Headphone(
                id: identity.id,
                name: identity.title,
                todaySeconds: devToday,
                totalSeconds: dev30d,
                dailySeconds: devWeek,
                monthSeconds: devMonth,
                last30DaysSeconds: dev30d,
                iconName: "headphones"
            ))
        }

        // 优先收录今日佩戴过的耳机，再按近 30 天时长补齐上限，并保留真实总设备数供截断提示。
        let limit = ListeningSnapshot.watchHeadphoneLimit
        var selected: [ListeningSnapshot.Headphone] = []
        var seen = Set<String>()
        for dev in allDeviceStats.filter({ $0.todaySeconds > 0 }).sorted(by: { $0.todaySeconds > $1.todaySeconds }) {
            guard selected.count < limit, seen.insert(dev.id).inserted else { continue }
            selected.append(dev)
        }
        for dev in allDeviceStats.sorted(by: { $0.totalSeconds > $1.totalSeconds }) {
            guard selected.count < limit, seen.insert(dev.id).inserted else { continue }
            selected.append(dev)
        }
        selected.sort { $0.totalSeconds > $1.totalSeconds }

        let avg30dDb = total30dSeconds > 0 ? 10.0 * log10(total30dEnergy / total30dSeconds) : nil
        let todayAvgDb = todayMeasured > 0 ? 10.0 * log10(todayEnergy / todayMeasured) : nil
        let weekTotalMeasured = weekMeasured.reduce(0, +)
        let weekTotalEnergy = weekEnergy.reduce(0, +)
        let weekAvgDb = weekTotalMeasured > 0 ? 10.0 * log10(weekTotalEnergy / weekTotalMeasured) : nil
        let dailyDb: [Double] = (0..<7).map { i in
            weekMeasured[i] > 0 ? 10.0 * log10(weekEnergy[i] / weekMeasured[i]) : 0
        }
        let monthSeconds = monthDaily.reduce(0, +)
        let monthActiveDays = monthDaily.filter { $0 > 0 }.count

        var snap = ListeningSnapshot(
            day: todayStart,
            todaySeconds: todaySeconds,
            dailySeconds: weekDaily,
            hourlySeconds: hourly,
            totalSeconds: total30dSeconds,
            sessions: todaySessions,
            language: language
        )
        snap.updatedAt = now
        snap.source = .watchLocal
        snap.coverageDays = 30
        snap.avgDb = avg30dDb
        snap.todayAvgDb = todayAvgDb
        snap.weekAvgDb = weekAvgDb
        snap.dailyAvgDb = dailyDb
        snap.monthSeconds = monthSeconds
        snap.monthActiveDays = monthActiveDays
        snap.monthDailySeconds = monthDaily
        snap.last30DaysSeconds = total30dSeconds
        snap.totalHeadphoneCount = allDeviceStats.count
        snap.headphones = selected
        return snap
    }

    private func unionTimeline(_ rows: [SampleRecord], lower: TimeInterval, upper: TimeInterval,
                               resolveID: (SampleRecord) -> String) -> [Portion] {
        var cursor = lower
        var result: [Portion] = []
        result.reserveCapacity(rows.count)
        for row in rows {
            let start = max(cursor, row.start)
            let end = min(upper, row.end)
            if end > start {
                result.append(Portion(start: start, end: end, db: row.db, deviceID: resolveID(row)))
                cursor = end
            }
        }
        return result
    }

    private func splitByHourAndDay(piece: Portion, calendar: Calendar, visit: (Date, Double) -> Void) {
        var cursor = piece.start
        while cursor < piece.end {
            let date = Date(timeIntervalSince1970: cursor)
            let nextHour = calendar.dateInterval(of: .hour, for: date)?.end.timeIntervalSince1970 ?? piece.end
            let nextDay = calendar.dateInterval(of: .day, for: date)?.end.timeIntervalSince1970 ?? piece.end
            let stop = min(piece.end, nextHour, nextDay)
            if stop <= cursor { break }
            visit(date, stop - cursor)
            cursor = stop
        }
    }

    private func countTodaySessions(timeline: [Portion], todayStart: TimeInterval, tomorrowStart: TimeInterval) -> Int {
        var durations: [Double] = []
        var activeEnd: TimeInterval?
        var activeDevice = ""
        var activeDuration = 0.0
        for piece in timeline {
            let start = max(todayStart, piece.start)
            let end = min(tomorrowStart, piece.end)
            guard end > start else { continue }
            if let prevEnd = activeEnd, piece.deviceID == activeDevice, start - prevEnd <= 180 {
                activeEnd = end
                activeDuration += end - start
            } else {
                if activeEnd != nil { durations.append(activeDuration) }
                activeEnd = end
                activeDevice = piece.deviceID
                activeDuration = end - start
            }
        }
        if activeEnd != nil { durations.append(activeDuration) }
        guard !durations.isEmpty else { return 0 }
        let counted = durations.filter { $0 >= 60 }
        return counted.isEmpty ? durations.count : counted.count
    }

    private static var fallbackCacheURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(localSnapshotFilename)
    }

    private static func loadLocalCache() -> ListeningSnapshot? {
        if let groupSnap = ListeningSnapshot.load(filename: localSnapshotFilename) { return groupSnap }
        guard let url = fallbackCacheURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ListeningSnapshot.self, from: data)
    }

    private static func saveLocalCache(_ snapshot: ListeningSnapshot) {
        if (try? snapshot.save(filename: localSnapshotFilename)) != nil { return }
        guard let url = fallbackCacheURL else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(snapshot).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private static func clearLocalCache() {
        try? ListeningSnapshot.clear(filename: localSnapshotFilename)
        if let url = fallbackCacheURL, FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
