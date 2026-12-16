// 核心聆听统计模型与离线计算引擎（会话合并、能量平均分贝、趋势与纪录）。

import Foundation

struct RawSample: Codable {
    var start: TimeInterval
    var end: TimeInterval
    var db: Double
    var name: String
    var mfr: String
    var model: String
    var lid: String
    var sourceName: String? = nil
    var isManual: Bool? = nil
    var deviceID: String? = nil
}

struct SessionInfo {
    var start: Date
    var end: Date
    var duration: Double
    var deviceName: String
}

struct LibraryStats {
    static let rhythmIntervalHours = 4
    static let rhythmBlocksPerDay = 24 / rhythmIntervalHours

    var dailyTotals: [String: Double] = [:]
    var dailyEnergy: [String: Double] = [:]
    var dailyMeasuredSeconds: [String: Double] = [:]
    var dailySessions: [String: [SessionInfo]] = [:]
    var hourlyTotals: [Int: Double] = [:]
    var weekdayTotals: [Int: Double] = [:]
    private var rhythmTotals = Array(repeating: 0.0, count: 7 * rhythmBlocksPerDay)
    var sourceTotals: [String: Double] = [:]
    var volumeBuckets: [(label: String, seconds: Double)] = [
        ("<60 dB", 0), ("60–70", 0), ("70–80", 0), ("80–85", 0), ("85–90", 0), ("≥90 dB", 0)
    ]
    var longestDay: (day: String, seconds: Double)?
    var longestSession: SessionInfo?
    var longestStreak: (days: Int, from: String, to: String)?
    var bestMonth: (month: String, seconds: Double)?

    mutating func addRhythm(seconds: Double, weekday: Int, hour: Int) {
        let block = hour / Self.rhythmIntervalHours
        rhythmTotals[(weekday - 1) * Self.rhythmBlocksPerDay + block] += seconds
    }

    func rhythmSeconds(weekday: Int, block: Int) -> Double {
        rhythmTotals[(weekday - 1) * Self.rhythmBlocksPerDay + block]
    }

    func avgDb(onDay key: String) -> Double? {
        guard let energy = dailyEnergy[key], let seconds = dailyMeasuredSeconds[key], seconds > 0 else { return nil }
        return 10 * log10(energy / seconds)
    }
}

struct DeviceStats: Identifiable {
    var id: String
    var displayName: String
    var subtitle: String
    var model = ""
    var totalSeconds = 0.0
    var measuredSeconds = 0.0
    var avgDb = 0.0
    var ge80Seconds = 0.0
    var sessionCount = 0
    var sessionTotalSeconds = 0.0
    var longestSession = 0.0
    var activeDayCount = 0
    var dailyAvgSeconds = 0.0
    var first: Date?
    var last: Date?
    var monthly: [(month: String, seconds: Double)] = []
    var library = LibraryStats()
    fileprivate var timeline: [StatsEngine.Portion] = []
    fileprivate var countedGap = 0

    init(id: String, displayName: String, subtitle: String, model: String = "") {
        self.id = id
        self.displayName = displayName
        self.subtitle = subtitle
        self.model = model
    }

    var ge80Percent: Double { measuredSeconds > 0 ? ge80Seconds / measuredSeconds * 100 : 0 }
    var avgSessionSeconds: Double { sessionCount > 0 ? sessionTotalSeconds / Double(sessionCount) : 0 }
    var activeDayAverage: Double { activeDayCount > 0 ? totalSeconds / Double(activeDayCount) : 0 }
}

struct StatsEngine {
    var calendar: Calendar

    init(timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.calendar = calendar
    }

    fileprivate struct Portion {
        var start: TimeInterval
        var end: TimeInterval
        var db: Double
        var name: String
        var deviceID: String = ""
        var source: String?
        var isManual: Bool = false
        var isGap: Bool = false
    }

    struct Computed {
        var devices: [DeviceStats]
        var combined: DeviceStats
    }

    private struct Identity: Hashable {
        var name: String
        var manufacturer: String
        var model: String
        // 仅当名称/厂商/型号三者全为空时用 localIdentifier 区分不同无名设备，避免混为一谈且兼容多端同步。
        var fallbackLocalID: String

        init(_ row: RawSample) {
            name = row.name
            manufacturer = row.mfr
            model = row.model
            fallbackLocalID = (row.name.isEmpty && row.mfr.isEmpty && row.model.isEmpty) ? row.lid : ""
        }

        /// 无损还原由 Identity.id 编码生成的原始设备标识，确保补记与原 HealthKit 设备归并为同一台。
        init?(decodingID rawID: String) {
            var fields: [String] = []
            var idx = rawID.startIndex
            while idx < rawID.endIndex && fields.count < 4 {
                guard let colon = rawID[idx...].firstIndex(of: ":"),
                      let byteCount = Int(rawID[idx..<colon]), byteCount >= 0 else { return nil }
                let contentStart = rawID.index(after: colon)
                guard let contentEnd = rawID.utf8.index(contentStart, offsetBy: byteCount, limitedBy: rawID.endIndex) else {
                    return nil
                }
                fields.append(String(rawID[contentStart..<contentEnd]))
                idx = contentEnd
            }
            guard (fields.count == 3 || fields.count == 4), idx == rawID.endIndex else { return nil }
            name = fields[0]
            manufacturer = fields[1]
            model = fields[2]
            fallbackLocalID = fields.count == 4 ? fields[3] : ""
        }

        var id: String {
            let parts = fallbackLocalID.isEmpty ? [name, manufacturer, model] : [name, manufacturer, model, fallbackLocalID]
            return parts.map { "\($0.utf8.count):\($0)" }.joined()
        }

        var title: String { name.isEmpty ? (model.isEmpty ? "未知耳机" : model) : name }
    }

    func compute(samples: [RawSample], countedGap: Int = 0) -> Computed {
        let samples = samples.filter { row in
            guard row.start.isFinite && row.end.isFinite && row.end > row.start else { return false }
            if row.isManual == true { return true }
            return row.db.isFinite && (0...180).contains(row.db)
        }.sorted {
            let lhsManual = $0.isManual == true ? 1 : 0
            let rhsManual = $1.isManual == true ? 1 : 0
            let lhsDb = $0.db.isFinite ? $0.db : -1
            let rhsDb = $1.db.isFinite ? $1.db : -1
            return ($0.start, lhsManual, $0.end, $0.lid, lhsDb) < ($1.start, rhsManual, $1.end, $1.lid, rhsDb)
        }
        // 仅由真实健康记录建立设备本地标识与稳定 ID 索引，避免手动补记覆盖设备原始元数据。
        var metadata: [String: Identity] = [:]
        var identityByID: [String: Identity] = [:]
        for row in samples where row.isManual != true {
            if !row.lid.isEmpty {
                metadata[row.lid] = Identity(row)
            }
        }
        for row in samples where row.isManual != true {
            let resolved = (!row.lid.isEmpty ? metadata[row.lid] : nil) ?? Identity(row)
            identityByID[resolved.id] = resolved
        }
        func resolveIdentity(_ row: RawSample) -> Identity {
            if let targetID = row.deviceID, !targetID.isEmpty {
                if let existing = identityByID[targetID] { return existing }
                if let decoded = Identity(decodingID: targetID) { return decoded }
            }
            if !row.lid.isEmpty, let existing = metadata[row.lid] { return existing }
            return Identity(row)
        }
        // 采用整型索引分组并流式归并时间轴，避免在内存中同时复制多份完整 RawSample 与 Portion 数组。
        var groupedIndices: [Identity: [Int]] = [:]
        for index in samples.indices {
            groupedIndices[resolveIdentity(samples[index]), default: []].append(index)
        }
        var devices: [DeviceStats] = []
        devices.reserveCapacity(groupedIndices.count)
        for (identity, indices) in groupedIndices {
            let subtitle = [identity.manufacturer, identity.model].filter { !$0.isEmpty }.joined(separator: " · ")
            var device = DeviceStats(id: identity.id, displayName: identity.title, subtitle: subtitle, model: identity.model)
            device.countedGap = countedGap
            let deviceTimeline = unionStreaming(indices: indices, in: samples) { _ in identity }
            devices.append(analyze(device, timeline: deviceTimeline))
        }
        groupedIndices.removeAll(keepingCapacity: false)
        devices.sort {
            if $0.totalSeconds != $1.totalSeconds { return $0.totalSeconds > $1.totalSeconds }
            return $0.id < $1.id
        }

        // 全部耳机共用一条时间轴，直接流式归并重叠样本且仅计一次，消除中间全量数组峰值内存。
        let combinedTimeline = unionStreaming(indices: samples.indices, in: samples) { resolveIdentity($0) }
        var allDevices = DeviceStats(id: "", displayName: "全部耳机", subtitle: "")
        allDevices.countedGap = countedGap
        let combined = analyze(allDevices, timeline: combinedTimeline)
        return Computed(devices: devices, combined: combined)
    }

    private func unionStreaming<Indices: Collection>(
        indices: Indices,
        in samples: [RawSample],
        resolve: (RawSample) -> Identity
    ) -> [Portion] where Indices.Element == Int {
        var end = -Double.infinity
        var result: [Portion] = []
        result.reserveCapacity(indices.count)
        for index in indices {
            let row = samples[index]
            let start = max(end, row.start)
            if row.end > start {
                let identity = resolve(row)
                let manual = row.isManual == true
                // 手动补记的分贝为估算值，剥离实测音量属性以免污染能量均量与高音量健康评估。
                result.append(Portion(start: start, end: row.end, db: manual ? .nan : row.db,
                                      name: identity.title, deviceID: identity.id, source: row.sourceName,
                                      isManual: manual))
                end = row.end
            }
        }
        return result
    }

    func merged(_ primary: DeviceStats, with others: [DeviceStats]) -> DeviceStats {
        var device = DeviceStats(id: primary.id, displayName: primary.displayName, subtitle: primary.subtitle,
                                 model: primary.model)
        device.countedGap = primary.countedGap
        let timeline = ([primary] + others).flatMap(\.timeline).filter { !$0.isGap }.map { item in
            Portion(start: item.start, end: item.end, db: item.db, name: primary.displayName,
                    deviceID: primary.id, source: item.source, isManual: item.isManual)
        }.sorted { ($0.start, $0.end) < ($1.start, $1.end) }
        return analyze(device, timeline: union(timeline))
    }

    /// union 和区间裁剪都保持时间片有序且互不重叠，结束时间也严格递增。
    /// 跳过所有恰好在起点或更早结束的记录，避免切换到最近日期时遍历整段历史。
    private func overlappingRange(_ timeline: [Portion], start: TimeInterval, end: TimeInterval) -> Range<Int> {
        guard start < end else { return timeline.startIndex..<timeline.startIndex }
        var lower = timeline.startIndex
        var upper = timeline.endIndex
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if timeline[middle].end <= start {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        var stop = lower
        while stop < timeline.endIndex && timeline[stop].start < end {
            stop += 1
        }
        return lower..<stop
    }

    /// 先在左右各扩展 1 条边界邻居的时间窗内补齐暂停空档，再裁剪到目标区间，确保跨午夜暂停分日统计与完整报告严格一致。
    private func clippedWithGaps(_ timeline: [Portion], start: TimeInterval, end: TimeInterval,
                                 maximumGap: Int) -> [Portion] {
        guard start < end, !timeline.isEmpty else { return [] }
        let range = overlappingRange(timeline, start: start, end: end)
        let scanStart = maximumGap > 0 ? max(timeline.startIndex, range.lowerBound - 1) : range.lowerBound
        let scanEnd = maximumGap > 0 ? min(timeline.endIndex, range.upperBound + 1) : range.upperBound
        var result: [Portion] = []
        for item in withCountedGaps(timeline[scanStart..<scanEnd], maximum: maximumGap) {
            let clippedStart = max(start, item.start)
            let clippedEnd = min(end, item.end)
            if clippedEnd > clippedStart {
                result.append(Portion(start: clippedStart, end: clippedEnd, db: item.db,
                                      name: item.name, deviceID: item.deviceID, source: item.source,
                                      isManual: item.isManual, isGap: item.isGap))
            }
        }
        return result
    }

    func report(for device: DeviceStats, in range: Range<Date>) -> DeviceStats {
        let start = range.lowerBound.timeIntervalSince1970
        let end = range.upperBound.timeIntervalSince1970
        let clipped = clippedWithGaps(device.timeline, start: start, end: end, maximumGap: device.countedGap)
        var report = DeviceStats(id: device.id, displayName: device.displayName, subtitle: device.subtitle, model: device.model)
        report.countedGap = device.countedGap
        return analyze(report, timeline: clipped, insertGaps: false)
    }

    func seconds(for device: DeviceStats, in range: Range<Date>, includeGaps: Bool = true,
                 includeManual: Bool = true) -> Double {
        let start = range.lowerBound.timeIntervalSince1970
        let end = range.upperBound.timeIntervalSince1970
        guard start < end else { return 0 }
        if includeGaps {
            let portions = clippedWithGaps(device.timeline, start: start, end: end, maximumGap: device.countedGap)
            var duration = 0.0
            for portion in portions {
                if !includeManual && portion.isManual { continue }
                duration += portion.end - portion.start
            }
            return duration
        }
        let slice = device.timeline[overlappingRange(device.timeline, start: start, end: end)]
        var duration = 0.0
        for portion in slice {
            if portion.isGap { continue }
            if !includeManual && portion.isManual { continue }
            duration += min(end, portion.end) - max(start, portion.start)
        }
        return duration
    }

    private func union(_ portions: [Portion]) -> [Portion] {
        var end = -Double.infinity
        var result: [Portion] = []
        for portion in portions {
            let start = max(end, portion.start)
            if portion.end > start {
                result.append(Portion(start: start, end: portion.end, db: portion.db,
                                      name: portion.name, deviceID: portion.deviceID, source: portion.source,
                                      isManual: portion.isManual, isGap: portion.isGap))
                end = portion.end
            }
        }
        return result
    }

    // 逐段插入估算空档，按唯一设备标识 deviceID 匹配，避免同名不同设备错误补算暂停时长。
    private func withCountedGaps(_ timeline: ArraySlice<Portion>, maximum: Int) -> some Sequence<Portion> {
        sequence(state: (remaining: timeline, previous: Optional<Portion>.none)) { state -> Portion? in
            guard let next = state.remaining.first else { return nil }
            if maximum > 0, let previous = state.previous, !previous.isGap, !next.isGap,
               previous.deviceID == next.deviceID,
               next.start > previous.end, next.start - previous.end <= Double(maximum) {
                // 实测片段留到下次迭代，空档只计时长，不计音量和来源。
                state.previous = nil
                return Portion(start: previous.end, end: next.start, db: .nan, name: next.name,
                               deviceID: next.deviceID, source: nil,
                               isManual: previous.isManual && next.isManual, isGap: true)
            }
            state.previous = next
            return state.remaining.popFirst()
        }
    }

    private func analyze(_ device: DeviceStats, timeline: [Portion], insertGaps: Bool = true) -> DeviceStats {
        var result = device
        guard let first = timeline.first, let last = timeline.last else { return result }
        result.timeline = timeline
        result.first = Date(timeIntervalSince1970: first.start)
        result.last = Date(timeIntervalSince1970: last.end)
        var energy = 0.0
        var measured = 0.0
        var library = LibraryStats()
        var months: [String: Double] = [:]
        var sessions: [SessionInfo] = []
        var current = SessionInfo(start: result.first!, end: result.first!, duration: 0, deviceName: first.name)
        var currentDeviceID = first.deviceID
        let effectiveGap = insertGaps ? result.countedGap : 0
        for portion in withCountedGaps(timeline[...], maximum: effectiveGap) {
            let duration = portion.end - portion.start
            let hasVolume = portion.db.isFinite && !portion.isManual && !portion.isGap
            let weight = hasVolume ? pow(10, portion.db / 10) : 0
            result.totalSeconds += duration
            if let source = portion.source, !source.isEmpty { library.sourceTotals[source, default: 0] += duration }
            if hasVolume {
                measured += duration
                energy += duration * weight
            }
            if hasVolume && portion.db >= 80 { result.ge80Seconds += duration }
            if portion.deviceID != currentDeviceID || portion.start - current.end.timeIntervalSince1970 > 180 {
                sessions.append(current)
                let start = Date(timeIntervalSince1970: portion.start)
                current = SessionInfo(start: start, end: start, duration: 0, deviceName: portion.name)
                currentDeviceID = portion.deviceID
            }
            current.end = Date(timeIntervalSince1970: portion.end)
            current.duration += duration
            let bucket: Int
            switch portion.db {
            case ..<60: bucket = 0
            case ..<70: bucket = 1
            case ..<80: bucket = 2
            case ..<85: bucket = 3
            case ..<90: bucket = 4
            default: bucket = 5
            }
            if hasVolume { library.volumeBuckets[bucket].seconds += duration }
            var cursor = portion.start
            while cursor < portion.end {
                let date = Date(timeIntervalSince1970: cursor)
                let nextHour = calendar.dateInterval(of: .hour, for: date)!.end.timeIntervalSince1970
                let nextDay = calendar.dateInterval(of: .day, for: date)!.end.timeIntervalSince1970
                let stop = min(portion.end, nextHour, nextDay)
                let seconds = stop - cursor
                let key = dayKey(date)
                let hour = calendar.component(.hour, from: date)
                let weekday = calendar.component(.weekday, from: date)
                library.hourlyTotals[hour, default: 0] += seconds
                library.weekdayTotals[weekday, default: 0] += seconds
                library.addRhythm(seconds: seconds, weekday: weekday, hour: hour)
                library.dailyTotals[key, default: 0] += seconds
                if hasVolume {
                    library.dailyEnergy[key, default: 0] += seconds * weight
                    library.dailyMeasuredSeconds[key, default: 0] += seconds
                }
                months[String(key.prefix(7)), default: 0] += seconds
                cursor = stop
            }
        }
        sessions.append(current)
        let counted = sessions.filter { $0.duration >= 60 }
        let effective = counted.isEmpty ? sessions : counted
        for session in effective {
            library.dailySessions[dayKey(session.start), default: []].append(session)
        }
        library.longestSession = effective.max { $0.duration < $1.duration }
        library.longestDay = library.dailyTotals.max { $0.value < $1.value }.map { ($0.key, $0.value) }
        library.bestMonth = months.max { $0.value < $1.value }.map { ($0.key, $0.value) }
        let days = library.dailyTotals.keys.sorted()
        library.longestStreak = streak(days)
        result.library = library
        result.monthly = months.keys.sorted().map { ($0, months[$0, default: 0]) }
        result.sessionCount = effective.count
        result.sessionTotalSeconds = effective.reduce(0) { $0 + $1.duration }
        result.longestSession = library.longestSession?.duration ?? 0
        result.measuredSeconds = measured
        result.avgDb = measured > 0 ? 10 * log10(energy / measured) : 0
        result.activeDayCount = days.count
        let span = calendar.dateComponents([.day], from: dayDate(days.first!)!, to: dayDate(days.last!)!).day ?? 0
        result.dailyAvgSeconds = result.totalSeconds / Double(span + 1)
        return result
    }

    private func streak(_ days: [String]) -> (days: Int, from: String, to: String)? {
        var best: (days: Int, from: String, to: String)?
        var previous: Date?
        var runStart = ""
        var count = 0
        for key in days {
            let date = dayDate(key)!
            if let previous, calendar.dateComponents([.day], from: previous, to: date).day == 1 {
                count += 1
            } else {
                runStart = key
                count = 1
            }
            if count > (best?.days ?? 0) { best = (count, runStart, key) }
            previous = date
        }
        return best
    }

    func dayKey(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    func dayDate(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
