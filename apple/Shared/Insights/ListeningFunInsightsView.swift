// 24 枚 Apple Watch 精工质感聆听成就勋章数据、聆听时光机卡片与勋章展柜视图（与 Web 端 1:1 对齐）。

import SwiftUI

/// 勋章 6 大主题系列。
enum ListeningBadgeCategory: String, CaseIterable, Identifiable {
    case all, milestone, streak, hearing, rhythm, gear, explore
    var id: String { rawValue }
    var title: String {
        switch self {
        case .all: return "全部分类"
        case .milestone: return "里程碑"
        case .streak: return "全勤"
        case .hearing: return "护耳"
        case .rhythm: return "节律"
        case .gear: return "装备"
        case .explore: return "探索"
        }
    }
}

/// 24 枚精工聆听成就勋章数据模型（与 Web 端 report-achievements.js 1:1 对齐）。
struct ListeningFunBadge: Identifiable, Equatable {
    let id: String
    let category: ListeningBadgeCategory
    let shape: BadgeMedalShapeKind
    let palette: BadgeMedalPalette
    let symbol: String
    let stamp: String
    let name: String
    let desc: String
    let progress: Double
    let detail: String
    let unlocked: Bool

    /// 按与实测平均分贝一致的实测时长口径折算等效每周暴露小时数，排除暂停空档与手动估算时长。
    static func whoWeeklyMeasuredHours(stats: DeviceStats, periodDays: Int?) -> Double {
        let measuredHours = stats.measuredSeconds / 3600.0
        guard measuredHours > 0 else { return 0 }
        let spanDays: Double
        if let periodDays, periodDays > 0 {
            spanDays = Double(periodDays)
        } else if stats.dailyAvgSeconds > 0 && stats.totalSeconds > 0 {
            spanDays = max(1.0, (stats.totalSeconds / stats.dailyAvgSeconds).rounded())
        } else {
            spanDays = Double(max(1, stats.activeDayCount))
        }
        return (measuredHours / spanDays) * 7.0
    }

    static func compute(stats: DeviceStats, deviceCount: Int,
                        topDeviceShare: Double? = nil, periodDays: Int? = nil) -> [ListeningFunBadge] {
        guard stats.totalSeconds > 0 else { return [] }
        let totalHours = stats.totalSeconds / 3600.0
        // 严格采用左闭右开小时边界：22:00–05:00（22..23, 0..4）、06:00–09:00（6..8）、07:00–09:00 与 17:00–19:00（7..8, 17..18）。
        let nightHours = [22, 23, 0, 1, 2, 3, 4].reduce(0.0) { $0 + stats.library.hourlyTotals[$1, default: 0] } / 3600.0
        let morningHours = [6, 7, 8].reduce(0.0) { $0 + stats.library.hourlyTotals[$1, default: 0] } / 3600.0
        let commuteHours = [7, 8, 17, 18].reduce(0.0) { $0 + stats.library.hourlyTotals[$1, default: 0] } / 3600.0
        let weekendSeconds = stats.library.weekdayTotals[1, default: 0] + stats.library.weekdayTotals[7, default: 0]
        let weekdaySeconds = max(1.0, stats.totalSeconds - weekendSeconds)
        let weekendBoost = (weekendSeconds / 2.0) > (weekdaySeconds / 5.0) * 1.15 && stats.activeDayCount >= 7
        let streakDays = stats.library.longestStreak?.days ?? 0
        let activeDays = stats.activeDayCount
        let sessions = stats.sessionCount
        let longestHours = stats.longestSession / 3600.0
        let longestDayHours = (stats.library.longestDay?.seconds ?? 0) / 3600.0
        let loudHours = stats.ge80Seconds / 3600.0
        let measuredHours = stats.measuredSeconds / 3600.0
        let hasAvgDb = stats.measuredSeconds > 0 && stats.avgDb.isFinite
        let quietGuard = hasAvgDb && stats.avgDb < 72.0 && stats.ge80Percent < 5.0 && measuredHours >= 5.0
        let whisperZen = hasAvgDb && stats.avgDb < 65.0 && measuredHours >= 5.0
        // 严格按 WHO 3 dB 减半律计算真实每周安全预算，并采用与实测平均分贝同口径的实测暴露小时数。
        let weeklyBudgetHours = hasAvgDb ? max(1e-6, 40.0 * pow(2.0, (80.0 - stats.avgDb) / 3.0)) : 40.0
        let weeklyActualHours = whoWeeklyMeasuredHours(stats: stats, periodDays: periodDays)
        let whoLoadPct = hasAvgDb ? Int((weeklyActualHours / weeklyBudgetHours * 100.0).rounded()) : 0
        let whoSafe = hasAvgDb && measuredHours >= 5.0 && whoLoadPct < 50
        let whoDetail = hasAvgDb ? (whoLoadPct > 999 ? ">999%" : "\(whoLoadPct)%") : "—"
        // 仅采信各耳机真实时长占比，不再按设备数量构造虚构比例。
        let resolvedTopShare: Double? = topDeviceShare.map { max(0.0, min(1.0, $0)) } ?? (deviceCount == 1 ? 1.0 : nil)
        let loyalReady = (resolvedTopShare ?? 0) >= 0.75 && totalHours >= 10.0
        let ultraReady = longestHours >= 5.0 || longestDayHours >= 8.0

        let defaults = UserDefaults.standard
        let hasCare = defaults.double(forKey: "headphoneTools.lastCare") > 0
        let hasLab = defaults.bool(forKey: ListeningAudioLabEngine.labUsedKey)
        let winterSnow = (defaults.object(forKey: WinterPreferences.snowfallKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let winterFrost = (defaults.object(forKey: WinterPreferences.frostKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let winterCap = (defaults.object(forKey: WinterPreferences.snowCapKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let hasWinter = winterSnow || winterFrost || winterCap

        return [
            // 系列一：里程碑殿堂
            ListeningFunBadge(
                id: "first-spark", category: .milestone, shape: .hexagon, palette: .mint, symbol: "sparkles", stamp: "10H",
                name: "初声启程", desc: "累计有效聆听时长突破 10 小时，开启你的声音档案",
                progress: min(1.0, totalHours / 10.0), detail: String(format: "%.1f / 10 h", totalHours), unlocked: totalHours >= 10.0
            ),
            ListeningFunBadge(
                id: "club-100", category: .milestone, shape: .hexagon, palette: .glacier, symbol: "mountain.2.fill", stamp: "100H",
                name: "百小时俱乐部", desc: "累计有效聆听时长突破 100 小时",
                progress: min(1.0, totalHours / 100.0), detail: "\(Int(totalHours.rounded())) / 100 h", unlocked: totalHours >= 100.0
            ),
            ListeningFunBadge(
                id: "master-500", category: .milestone, shape: .hexagon, palette: .rose, symbol: "opticaldisc.fill", stamp: "500H",
                name: "五百小时大师", desc: "累计有效聆听时长突破 500 小时",
                progress: min(1.0, totalHours / 500.0), detail: "\(Int(totalHours.rounded())) / 500 h", unlocked: totalHours >= 500.0
            ),
            ListeningFunBadge(
                id: "hall-1000", category: .milestone, shape: .hexagon, palette: .gold, symbol: "crown.fill", stamp: "1000H",
                name: "千小时殿堂", desc: "累计有效聆听时长突破 1,000 小时",
                progress: min(1.0, totalHours / 1000.0), detail: "\(Int(totalHours.rounded())) / 1,000 h", unlocked: totalHours >= 1000.0
            ),
            // 系列二：全勤与坚持
            ListeningFunBadge(
                id: "streak-7", category: .streak, shape: .ring, palette: .emerald, symbol: "waveform.path", stamp: "7D",
                name: "七日律动", desc: "最长连续打卡聆听达到 7 天及以上",
                progress: min(1.0, Double(streakDays) / 7.0), detail: "\(streakDays) / 7", unlocked: streakDays >= 7
            ),
            ListeningFunBadge(
                id: "streak-14", category: .streak, shape: .ring, palette: .cobalt, symbol: "calendar.badge.checkmark", stamp: "14D",
                name: "全勤听友", desc: "最长连续打卡聆听达到 14 天及以上",
                progress: min(1.0, Double(streakDays) / 14.0), detail: "\(streakDays) / 14", unlocked: streakDays >= 14
            ),
            ListeningFunBadge(
                id: "streak-30", category: .streak, shape: .ring, palette: .amethyst, symbol: "moon.stars.fill", stamp: "30D",
                name: "满月长情", desc: "最长连续打卡聆听达到 30 天及以上",
                progress: min(1.0, Double(streakDays) / 30.0), detail: "\(streakDays) / 30", unlocked: streakDays >= 30
            ),
            ListeningFunBadge(
                id: "active-100", category: .streak, shape: .ring, palette: .gold, symbol: "sun.max.fill", stamp: "100D",
                name: "百日相伴", desc: "报告中累计活跃聆听天数达到 100 天",
                progress: min(1.0, Double(activeDays) / 100.0), detail: "\(activeDays) / 100", unlocked: activeDays >= 100
            ),
            // 系列三：护耳与声压
            ListeningFunBadge(
                id: "ear-guardian", category: .hearing, shape: .shield, palette: .emerald, symbol: "checkmark.shield.fill", stamp: "SAFE",
                name: "护耳卫士", desc: "平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%",
                progress: quietGuard ? 1.0 : (hasAvgDb ? min(0.92, totalHours / 5.0 * 0.5 + (stats.avgDb < 75.0 ? 0.42 : 0.1)) : 0.0),
                detail: hasAvgDb ? String(format: "%.1f dB", stats.avgDb) : "—", unlocked: quietGuard
            ),
            ListeningFunBadge(
                id: "whisper-zen", category: .hearing, shape: .shield, palette: .mint, symbol: "leaf.fill", stamp: "ZEN",
                name: "轻声禅意", desc: "平均音量保持在 65 dB 以下且实测累计超过 5 小时",
                progress: whisperZen ? 1.0 : (hasAvgDb ? min(0.9, max(0.1, (75.0 - stats.avgDb) / 10.0) * min(1.0, totalHours / 5.0)) : 0.0),
                detail: hasAvgDb ? String(format: "%.1f dB", stats.avgDb) : "—", unlocked: whisperZen
            ),
            ListeningFunBadge(
                id: "who-safe", category: .hearing, shape: .shield, palette: .glacier, symbol: "globe.asia.australia.fill", stamp: "WHO",
                name: "WHO 安全模范", desc: "基于 WHO 80 dB / 40h 模型的平均周暴露负荷低于 50%",
                progress: whoSafe ? 1.0 : (hasAvgDb ? max(0.05, min(0.92, Double(max(0, 100 - whoLoadPct)) / 60.0)) : 0.0),
                detail: whoDetail, unlocked: whoSafe
            ),
            ListeningFunBadge(
                id: "bass-thunder", category: .hearing, shape: .shield, palette: .crimson, symbol: "flame.fill", stamp: "80+dB",
                name: "澎湃声浪", desc: "累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）",
                progress: min(1.0, loudHours / 5.0), detail: String(format: "%.1f / 5 h", loudHours), unlocked: loudHours >= 5.0
            ),
            // 系列四：昼夜与节律
            ListeningFunBadge(
                id: "early-bird", category: .rhythm, shape: .ring, palette: .amber, symbol: "sunrise.fill", stamp: "AM",
                name: "清晨醒耳派", desc: "在早间 06:00 至 09:00 累计聆听达到 5 小时",
                progress: min(1.0, morningHours / 5.0), detail: String(format: "%.1f / 5 h", morningHours), unlocked: morningHours >= 5.0
            ),
            ListeningFunBadge(
                id: "commute-pro", category: .rhythm, shape: .ring, palette: .cobalt, symbol: "tram.fill", stamp: "RUSH",
                name: "通勤节奏师", desc: "早晚通勤时段（07:00–09:00 与 17:00–19:00）累计达到 15 小时",
                progress: min(1.0, commuteHours / 15.0), detail: String(format: "%.1f / 15 h", commuteHours), unlocked: commuteHours >= 15.0
            ),
            ListeningFunBadge(
                id: "night-owl", category: .rhythm, shape: .ring, palette: .amethyst, symbol: "moon.zzz.fill", stamp: "LATE",
                name: "深夜电台主", desc: "在 22:00 至凌晨 05:00 累计聆听达到 10 小时",
                progress: min(1.0, nightHours / 10.0), detail: String(format: "%.1f / 10 h", nightHours), unlocked: nightHours >= 10.0
            ),
            ListeningFunBadge(
                id: "weekend-hifi", category: .rhythm, shape: .ring, palette: .rose, symbol: "cup.and.saucer.fill", stamp: "WKND",
                name: "周末发烧友", desc: "周末日均聆听时长比工作日高出 15% 以上",
                progress: weekendBoost ? 1.0 : 0.45, detail: L10n.text(weekendBoost ? "已达成" : "差一点"), unlocked: weekendBoost
            ),
            // 系列五：装备与发烧
            ListeningFunBadge(
                id: "loyal-pair", category: .gear, shape: .octagon, palette: .obsidian, symbol: "headphones", stamp: "MAIN",
                name: "本命主力机", desc: "单一主力耳机占总聆听时长 75% 以上且累计超过 10 小时",
                progress: loyalReady ? 1.0 : (resolvedTopShare.map { min(0.92, ($0 / 0.75) * min(1.0, totalHours / 10.0)) } ?? 0.0),
                detail: resolvedTopShare.map { "\(Int(($0 * 100).rounded()))%" } ?? "—", unlocked: loyalReady
            ),
            ListeningFunBadge(
                id: "multi-rig", category: .gear, shape: .octagon, palette: .glacier, symbol: "hifispeaker.2.fill", stamp: "3 RIG",
                name: "多修玩家", desc: "报告中至少累计使用 3 款不同的耳机或音频设备",
                progress: min(1.0, Double(deviceCount) / 3.0), detail: "\(deviceCount) / 3", unlocked: deviceCount >= 3
            ),
            ListeningFunBadge(
                id: "gear-collector", category: .gear, shape: .octagon, palette: .gold, symbol: "diamond.fill", stamp: "5 RIG",
                name: "耳机收藏家", desc: "报告中累计体验 5 款及以上不同的音频设备",
                progress: min(1.0, Double(deviceCount) / 5.0), detail: "\(deviceCount) / 5", unlocked: deviceCount >= 5
            ),
            ListeningFunBadge(
                id: "session-100", category: .gear, shape: .octagon, palette: .emerald, symbol: "waveform.path.ecg", stamp: "100×",
                name: "百次佩戴", desc: "累计有效佩戴次数达到 100 次及以上",
                progress: min(1.0, Double(sessions) / 100.0), detail: "\(sessions) / 100", unlocked: sessions >= 100
            ),
            // 系列六：极限与探索
            ListeningFunBadge(
                id: "marathon", category: .explore, shape: .crest, palette: .amber, symbol: "bolt.fill", stamp: "3H+",
                name: "马拉松听众", desc: "单次连续佩戴聆听最长达到 3 小时",
                progress: min(1.0, longestHours / 3.0), detail: String(format: "%.1f / 3 h", longestHours), unlocked: longestHours >= 3.0
            ),
            ListeningFunBadge(
                id: "ultra-marathon", category: .explore, shape: .crest, palette: .obsidian, symbol: "scope", stamp: "ULTRA",
                name: "深潜沉浸者", desc: "单次连续佩戴突破 5 小时，或单日累计聆听突破 8 小时",
                progress: min(1.0, max(longestHours / 5.0, longestDayHours / 8.0)),
                detail: String(format: "%.1f h", max(longestHours, longestDayHours)), unlocked: ultraReady
            ),
            ListeningFunBadge(
                id: "care-master", category: .explore, shape: .crest, palette: .mint, symbol: "wand.and.stars", stamp: "LAB",
                name: "设备管家", desc: "在耳机工具完成一次除尘护理打卡或听音实验",
                progress: (hasCare || hasLab) ? 1.0 : 0.0, detail: L10n.text((hasCare || hasLab) ? "已完成" : "待体验"), unlocked: hasCare || hasLab
            ),
            ListeningFunBadge(
                id: "winter-warm", category: .explore, shape: .crest, palette: .glacier, symbol: "snowflake", stamp: "SNOW",
                name: "冬夜暖耳", desc: "开启任意冬日氛围特效并细读你的聆听报告",
                progress: hasWinter ? 1.0 : 0.0, detail: L10n.text(hasWinter ? "氛围满格" : "去配色开启"), unlocked: hasWinter
            ),
        ]
    }
}

/// 完整 6 项生活刻度「聆听时光机」+ 趣味金句 + WHO 暴露负荷卡片（全 Apple 端共享）。
struct ListeningTimeMachineCard: View {
    let stats: DeviceStats
    let anchor: Date
    let deviceCount: Int
    var topDeviceShare: Double? = nil
    var periodDays: Int? = nil
    @Environment(\.locale) private var locale

    private struct MetricTile: Identifiable {
        let id: String
        let icon: String
        let value: String
        let label: String
        let sub: String
    }

    var body: some View {
        let totalMinutes = stats.totalSeconds / 60.0
        let hours = stats.totalSeconds / 3600.0
        let albums = max(1, Int((totalMinutes / 45.0).rounded()))
        let flights = hours / 14.0
        let lotr = hours / 11.4
        let charges = max(1, Int((hours / 5.0).rounded()))
        let kwh = String(format: "%.2f", Double(charges) * 0.45 / 1000.0)
        let concerts = max(1, Int((totalMinutes / 90.0).rounded()))
        let continuousDays = String(format: "%.1f d", hours / 24.0)

        let tiles: [MetricTile] = [
            MetricTile(id: "albums", icon: "💿", value: albums.formatted(.number.locale(locale)),
                       label: L10n.text("张完整黑胶专辑"), sub: L10n.text("按每张 45 分钟换算")),
            MetricTile(id: "flights", icon: "✈️", value: String(format: "%.1f", flights),
                       label: L10n.text("趟北京飞纽约航程"), sub: L10n.text("按单程 14 小时飞行估算")),
            MetricTile(id: "lotr", icon: "🎬", value: String(format: "%.1f", lotr),
                       label: L10n.text("遍《指环王》三部曲"), sub: L10n.text("按加长版 11.4 小时计")),
            MetricTile(id: "charges", icon: "🔋", value: charges.formatted(.number.locale(locale)),
                       label: L10n.text("轮 AirPods 满电续航"), sub: L10n.format("约合耗电 %@ 度", kwh)),
            MetricTile(id: "concerts", icon: "🎹", value: concerts.formatted(.number.locale(locale)),
                       label: L10n.text("场现场音乐会"), sub: L10n.text("按标准 90 分钟一场计")),
            MetricTile(id: "days", icon: "🌍", value: continuousDays,
                       label: L10n.text("昼夜不眠连播天数"), sub: L10n.text("全天候沉浸折算")),
        ]

        let unlockedCount = ListeningFunBadge.compute(
            stats: stats,
            deviceCount: deviceCount,
            topDeviceShare: topDeviceShare,
            periodDays: periodDays
        ).filter(\.unlocked).count
        let quote = hours >= 100
            ? L10n.format("累计听了 %@ 张专辑，相当于绕飞跨洋航线 %@ 趟", albums.formatted(.number.locale(locale)), String(format: "%.1f", flights))
            : L10n.format("已循环约 %@ 张黑胶专辑 · 解锁 %lld 枚聆听勋章", albums.formatted(.number.locale(locale)), Int64(unlockedCount))

        let hasMeasuredDb = stats.measuredSeconds > 0 && stats.avgDb.isFinite
        // 仅使用实测音频暴露时长与实测平均分贝计算 WHO 暴露负荷，排除估算暂停空档与手动补记时长。
        let weeklyActualHours = ListeningFunBadge.whoWeeklyMeasuredHours(stats: stats, periodDays: periodDays)
        let weeklyBudgetHours = hasMeasuredDb ? max(1e-6, 40.0 * pow(2.0, (80.0 - stats.avgDb) / 3.0)) : 40.0
        let whoRatio = hasMeasuredDb ? (weeklyActualHours / weeklyBudgetHours) : 0.0
        let whoPctInt = Int((whoRatio * 100.0).rounded())
        let whoPercentText = hasMeasuredDb ? (whoPctInt > 999 ? ">999%" : "\(whoPctInt)%") : "—"
        let whoProgress = hasMeasuredDb ? min(1.0, max(0.04, whoRatio)) : 0.0
        let whoColor: Color = !hasMeasuredDb ? .secondary : (whoRatio >= 0.85 ? .red : (whoRatio >= 0.55 ? .orange : .green))
        let whoSummaryText: String = {
            if !hasMeasuredDb { return "当前记录不含实测分贝数据，暂无法计算 WHO 声暴露负荷。" }
            if whoRatio >= 1.0 { return "当前周期暴露负荷已超出 WHO 每周参考上限，建议立即调低音量并减少佩戴。" }
            if whoRatio >= 0.85 { return "本周或当前周期暴露负荷偏高，建议适度降低音量。" }
            return "基于 WHO 模型的平均声暴露负荷处于安全范围。"
        }()

        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(L10n.text("聆听时光机"), systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Text(L10n.text("生活刻度换算"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(tiles) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(item.icon)
                            Text(item.value)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        Text(item.label)
                            .font(.caption.weight(.semibold))
                            .lineLimit(2)
                        Text(item.sub)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(11)
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            Text("✦ \(quote)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.accentColor)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("WHO 暴露负荷"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(whoPercentText)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(whoColor)
                }
                ProgressView(value: whoProgress)
                    .tint(whoColor)
                Text(L10n.text(whoSummaryText))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// 24 枚 Apple Watch 精工金属「聆听成就勋章墙」（支持状态筛选、6 大系列筛选与点击 3D 翻转检视）。
struct ListeningAchievementWallView: View {
    enum FilterMode: String, CaseIterable, Identifiable {
        case all, unlocked, locked
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: return L10n.text("全部徽章")
            case .unlocked: return L10n.text("已解锁")
            case .locked: return L10n.text("待解锁")
            }
        }
    }

    let stats: DeviceStats
    let deviceCount: Int
    var topDeviceShare: Double? = nil
    var periodDays: Int? = nil
    @State private var filter: FilterMode = .all
    @State private var category: ListeningBadgeCategory = .all
    @State private var inspectedBadge: ListeningFunBadge?

    var body: some View {
        let all = ListeningFunBadge.compute(
            stats: stats,
            deviceCount: deviceCount,
            topDeviceShare: topDeviceShare,
            periodDays: periodDays
        )
        let unlockedCount = all.filter(\.unlocked).count
        let visible = all.filter { badge in
            if filter == .unlocked && !badge.unlocked { return false }
            if filter == .locked && badge.unlocked { return false }
            if category != .all && badge.category != category { return false }
            return true
        }
        let cols = [GridItem(.adaptive(minimum: 108), spacing: 10)]

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("聆听成就勋章"), systemImage: "medal.fill")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Text(L10n.format("已解锁 %lld / %lld 枚", Int64(unlockedCount), Int64(all.count)))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Picker(L10n.text("勋章筛选"), selection: $filter) {
                ForEach(FilterMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(ListeningBadgeCategory.allCases) { item in
                        let active = category == item
                        Button {
                            category = item
                        } label: {
                            Text(L10n.text(item.title))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(active ? Color.accentColor : .secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    active ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if visible.isEmpty {
                Text(L10n.text("当前筛选下没有徽章。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 14)
            } else {
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(visible) { badge in
                        Button {
                            inspectedBadge = badge
                        } label: {
                            VStack(spacing: 6) {
                                BadgeMedalView(badge: badge, size: 64)
                                Text(L10n.text(badge.name))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(badge.unlocked ? .primary : .secondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(badge.detail)
                                    .font(.system(size: 10).monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 6)
                            .background(
                                (badge.unlocked ? badge.palette.accentColor.opacity(0.09) : Color.primary.opacity(0.035)),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(
                                        badge.unlocked ? badge.palette.accentColor.opacity(0.32) : Color.primary.opacity(0.07),
                                        lineWidth: 0.8
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .sheet(item: $inspectedBadge) { badge in
            BadgeMedalInspectorSheet(badge: badge)
        }
    }
}
