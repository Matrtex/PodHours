import Foundation

/// 合并和隐藏只影响设备视图，全部耳机始终使用跨设备去重后的原始时间轴。
struct DeviceOrganization: Equatable {
    struct Request: Equatable {
        let revision: UUID?
        let layout: DeviceOrganization
    }

    let groups: [String: String]
    let hidden: Set<String>

    func apply(to devices: [DeviceStats]) -> [DeviceStats] {
        if groups.isEmpty {
            return hidden.isEmpty ? devices : devices.filter { !hidden.contains($0.id) }
        }
        let available = Set(devices.map(\.id))
        let grouped = Dictionary(grouping: devices) { device -> String in
            if let parent = groups[device.id], available.contains(parent) { return parent }
            return device.id
        }
        let engine = StatsEngine()
        return devices.compactMap { device in
            guard !hidden.contains(device.id), let members = grouped[device.id] else { return nil }
            let others = members.filter { $0.id != device.id && !hidden.contains($0.id) }
            return others.isEmpty ? device : engine.merged(device, with: others)
        }
    }
}

/// 一次读取生成一份快照。导出日期相同的不同文件和重新分组的结果也有独立版本。
struct ListeningLibrary {
    private(set) var revision = UUID()
    let source: ReportSource
    let observedAt: Date
    let coverageStart: Date?
    let includesWeek: Bool
    let gap: Int
    let stats: StatsEngine.Computed
    /// 仅包含实测健康记录（排除手动补记）的汇总统计，供排行榜提交与自动同步使用。
    let leaderboardCombined: DeviceStats?
    let anchorReport: DeviceStats?
    private(set) var organization: DeviceOrganization
    private(set) var devices: [DeviceStats]

    var combined: DeviceStats? { stats.combined.totalSeconds > 0 ? stats.combined : nil }

    init(source: ReportSource, observedAt: Date, coverageStart: Date? = nil, includesWeek: Bool = true,
         gap: Int, stats: StatsEngine.Computed, leaderboardCombined: DeviceStats? = nil,
         organization: DeviceOrganization) {
        self.source = source
        self.observedAt = observedAt
        self.coverageStart = coverageStart
        self.includesWeek = includesWeek
        self.gap = gap
        self.stats = stats
        let resolvedLeaderboard = leaderboardCombined ?? (stats.combined.totalSeconds > 0 ? stats.combined : nil)
        self.leaderboardCombined = (resolvedLeaderboard?.totalSeconds ?? 0) > 0 ? resolvedLeaderboard : nil
        self.organization = organization
        devices = organization.apply(to: stats.devices)
        // 首页、提醒和伴侣端共用后台计算的读取日或导出日快照。
        let engine = StatsEngine()
        if stats.combined.totalSeconds > 0, let day = engine.calendar.dateInterval(of: .day, for: observedAt) {
            anchorReport = engine.report(for: stats.combined, in: day.start..<day.end)
        } else {
            anchorReport = nil
        }
    }

    init(export: HealthExport, gap: Int, organization: DeviceOrganization) {
        let stats = StatsEngine().compute(samples: export.samples, countedGap: gap)
        self.init(source: .imported, observedAt: export.date, gap: gap, stats: stats, organization: organization)
    }

    func reorganized(using layout: DeviceOrganization) -> Self {
        var updated = self
        updated.revision = UUID()
        updated.organization = layout
        updated.devices = layout.apply(to: stats.devices)
        return updated
    }
}
