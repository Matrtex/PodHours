// 桌面小组件、Apple Watch 与灵动岛共享快照发布器。

import Foundation
import WidgetKit

/// 小组件、Watch 和实时活动共享一次计算得到的设备列表与时间基准。
@MainActor
struct ListeningSnapshotPublisher {
    let library: ListeningLibrary?
    let source: ReportSource
    let preferences: Preferences

    func publish() {
        refreshLiveActivity()
        let engine = StatsEngine()
        let observedAt = library?.observedAt
        let day = engine.calendar.startOfDay(for: observedAt ?? Date())
        do {
            if let library, let device = library.combined, let stats = library.anchorReport {
                let dayKeys = (-6...0).map { offset in
                    engine.calendar.date(byAdding: .day, value: offset, to: day).map(engine.dayKey)
                }
                let last30DayKeys = (-29...0).compactMap { offset in
                    engine.calendar.date(byAdding: .day, value: offset, to: day).map(engine.dayKey)
                }
                func recentTotals(for library: LibraryStats) -> [Double] {
                    dayKeys.map { key in key.flatMap { library.dailyTotals[$0] } ?? 0 }
                }
                func rolling30Total(for library: LibraryStats) -> Double {
                    last30DayKeys.reduce(0) { $0 + (library.dailyTotals[$1] ?? 0) }
                }
                let recentDb: [Double] = dayKeys.map { key in
                    key.flatMap { device.library.avgDb(onDay: $0) } ?? 0
                }
                // 按实测声能与时长加权计算近 7 天平均分贝，避免对手表端每日 dB 直接做算术平均。
                let weekEnergy = dayKeys.reduce(0.0) { acc, key in
                    acc + (key.flatMap { device.library.dailyEnergy[$0] } ?? 0)
                }
                let weekMeasured = dayKeys.reduce(0.0) { acc, key in
                    acc + (key.flatMap { device.library.dailyMeasuredSeconds[$0] } ?? 0)
                }
                let weekAvgDb: Double? = weekMeasured > 0 ? 10.0 * log10(weekEnergy / weekMeasured) : nil
                let monthComps = engine.calendar.dateComponents([.year, .month], from: day)
                let monthPrefix = String(format: "%04d-%02d", monthComps.year ?? 2026, monthComps.month ?? 1)
                let daysInMonth = engine.calendar.range(of: .day, in: .month, for: day)?.count ?? 30
                let monthSeries = (1...daysInMonth).map { d -> Double in
                    device.library.dailyTotals[String(format: "%@-%02d", monthPrefix, d), default: 0]
                }
                let monthTotal = monthSeries.reduce(0, +)
                let monthActive = monthSeries.filter { $0 > 0 }.count
                let includesWeek = library.includesWeek
                let coverageDays: Int? = library.coverageStart.map { startDate in
                    let startDay = engine.calendar.startOfDay(for: startDate)
                    let tomorrow = engine.calendar.date(byAdding: .day, value: 1, to: day) ?? day
                    return max(1, engine.calendar.dateComponents([.day], from: startDay, to: tomorrow).day ?? 1)
                }
                let includes30Days = coverageDays.map { $0 >= 30 } ?? true
                var snapshot = ListeningSnapshot(day: day, todaySeconds: stats.totalSeconds,
                                                 dailySeconds: includesWeek ? recentTotals(for: device.library) : [],
                                                 hourlySeconds: (0..<24).map { stats.library.hourlyTotals[$0] ?? 0 },
                                                 totalSeconds: device.totalSeconds, sessions: stats.sessionCount,
                                                 language: preferences.resolvedLanguage)
                snapshot.updatedAt = observedAt
                snapshot.source = .phone
                snapshot.coverageDays = coverageDays
                snapshot.dailyGoalMinutes = source == .health && preferences.dailyLimit > 0 ? preferences.dailyLimit : nil
                snapshot.avgDb = device.measuredSeconds > 0 ? device.avgDb : nil
                snapshot.todayAvgDb = stats.measuredSeconds > 0 ? stats.avgDb : nil
                snapshot.weekAvgDb = includesWeek ? weekAvgDb : nil
                snapshot.dailyAvgDb = includesWeek ? recentDb : nil
                snapshot.monthSeconds = monthTotal
                snapshot.monthActiveDays = monthActive
                snapshot.monthDailySeconds = monthSeries
                snapshot.last30DaysSeconds = includes30Days ? rolling30Total(for: device.library) : nil
                snapshot.totalHeadphoneCount = library.devices.count
                snapshot.featuredHeadphoneID = DevicePortfolioStore.shared.featuredDeviceID
                let effectiveThemeRaw = preferences.theme.resolvedEffective.rawValue
                snapshot.themeRaw = effectiveThemeRaw
                snapshot.autoHolidayEnabled = ThemeChoice.autoHolidayEnabled
                ListeningSnapshot.saveAppTheme(effectiveThemeRaw)
                let todayKey = engine.dayKey(day)
                let limit = ListeningSnapshot.watchHeadphoneLimit
                var selectedDevices: [DeviceStats] = []
                var seenIDs = Set<String>()
                func appendCandidate(_ item: DeviceStats) {
                    guard selectedDevices.count < limit, seenIDs.insert(item.id).inserted else { return }
                    selectedDevices.append(item)
                }
                // 优先收录今日有佩戴记录的耳机（按今日时长降序），防止 Siri 查询今日最常用耳机时漏掉新设备。
                let todayActive = library.devices
                    .filter { ($0.library.dailyTotals[todayKey] ?? 0) > 0 }
                    .sorted {
                        let lhs = $0.library.dailyTotals[todayKey, default: 0]
                        let rhs = $1.library.dailyTotals[todayKey, default: 0]
                        return lhs != rhs ? lhs > rhs : $0.totalSeconds > $1.totalSeconds
                    }
                for item in todayActive { appendCandidate(item) }
                if let featuredID = snapshot.featuredHeadphoneID,
                   let featured = library.devices.first(where: { $0.id == featuredID }) {
                    appendCandidate(featured)
                }
                for item in library.devices { appendCandidate(item) }
                snapshot.headphones = selectedDevices.sorted { $0.totalSeconds > $1.totalSeconds }.map {
                    let devMonth = $0.monthly.first { $0.month == monthPrefix }?.seconds ?? 0
                    return ListeningSnapshot.Headphone(
                        id: $0.id,
                        name: preferences.name(for: $0),
                        todaySeconds: $0.library.dailyTotals[todayKey, default: 0],
                        totalSeconds: $0.totalSeconds,
                        dailySeconds: includesWeek ? recentTotals(for: $0.library) : nil,
                        monthSeconds: devMonth,
                        last30DaysSeconds: includes30Days ? rolling30Total(for: $0.library) : nil,
                        iconName: preferences.model(for: $0).map(Fmt.symbol)
                    )
                }
                try snapshot.save()
                WatchSummarySync.shared.publish(snapshot)
            } else {
                try ListeningSnapshot.clear()
                WatchSummarySync.shared.publish(nil)
            }
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            // 小组件缓存写入失败时保留上一份可用快照。
            print("Listening widget snapshot: \(error.localizedDescription)")
        }
    }

    private func refreshLiveActivity() {
        guard #available(iOS 16.2, *) else { return }
        let activity = ListeningLiveActivity.shared
        let engine = StatsEngine()
        let now = Date()
        guard source == .health else {
            activity.clear()
            return
        }
        // 冷启动等待 HealthKit 读取时，系统仍可显示未过期的上一份快照。
        guard let lastUpdated = library?.observedAt else { return }
        guard engine.calendar.isDate(lastUpdated, inSameDayAs: now),
              let day = engine.calendar.dateInterval(of: .day, for: now),
              let device = library?.stats.combined, device.totalSeconds > 0 else {
            activity.clear()
            return
        }
        let seconds = device.library.dailyTotals[engine.dayKey(now), default: 0]
        activity.publish(day: day.start, endOfDay: day.end, seconds: seconds, goalMinutes: preferences.dailyLimit,
                         updatedAt: lastUpdated, language: preferences.resolvedLanguage)
    }
}
