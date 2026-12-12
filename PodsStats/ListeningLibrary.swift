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
    let revision = UUID()
    let source: ReportSource
    let observedAt: Date
    let coverageStart: Date?
    let includesWeek: Bool
    let gap: Int
    let stats: StatsEngine.Computed
    let organization: DeviceOrganization
    let devices: [DeviceStats]

    init(source: ReportSource, observedAt: Date, coverageStart: Date? = nil, includesWeek: Bool = true,
         gap: Int, stats: StatsEngine.Computed, organization: DeviceOrganization) {
        self.source = source
        self.observedAt = observedAt
        self.coverageStart = coverageStart
        self.includesWeek = includesWeek
        self.gap = gap
        self.stats = stats
        self.organization = organization
        devices = organization.apply(to: stats.devices)
    }

    init(export: HealthExport, gap: Int, organization: DeviceOrganization) {
        let stats = StatsEngine().compute(samples: export.samples, countedGap: gap)
        self.init(source: .imported, observedAt: export.date, gap: gap, stats: stats, organization: organization)
    }

    func reorganized(using layout: DeviceOrganization) -> Self {
        Self(source: source, observedAt: observedAt, coverageStart: coverageStart, includesWeek: includesWeek,
             gap: gap, stats: stats, organization: layout)
    }
}
