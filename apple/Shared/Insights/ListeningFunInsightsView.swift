import SwiftUI

/// 12 枚完整聆听成就勋章数据模型（与 Web 端 report-achievements.js 1:1 对齐）。
struct ListeningFunBadge: Identifiable, Equatable {
    let id: String
    let icon: String
    let name: String
    let desc: String
    let progress: Double
    let detail: String
    let unlocked: Bool

    static func compute(stats: DeviceStats, deviceCount: Int) -> [ListeningFunBadge] {
        guard stats.totalSeconds > 0 else { return [] }
        let totalHours = stats.totalSeconds / 3600.0
        let nightHours = [22, 23, 0, 1, 2, 3, 4, 5].reduce(0.0) { $0 + stats.library.hourlyTotals[$1, default: 0] } / 3600.0
        let morningHours = [6, 7, 8, 9].reduce(0.0) { $0 + stats.library.hourlyTotals[$1, default: 0] } / 3600.0
        let weekendSeconds = stats.library.weekdayTotals[1, default: 0] + stats.library.weekdayTotals[7, default: 0]
        let weekdaySeconds = max(1.0, stats.totalSeconds - weekendSeconds)
        let weekendBoost = (weekendSeconds / 2.0) > (weekdaySeconds / 5.0) * 1.15 && stats.activeDayCount >= 7
        let streakDays = stats.library.longestStreak?.days ?? 0
        let longestHours = stats.longestSession / 3600.0
        let loudHours = stats.ge80Seconds / 3600.0
        let hasAvgDb = stats.measuredSeconds > 0
        let quietGuard = hasAvgDb && stats.avgDb < 72.0 && stats.ge80Percent < 5.0 && totalHours >= 5.0

        let defaults = UserDefaults.standard
        let hasCare = defaults.double(forKey: "headphoneTools.lastCare") > 0
        let hasLab = defaults.bool(forKey: ListeningAudioLabEngine.labUsedKey)
        let winterSnow = (defaults.object(forKey: WinterPreferences.snowfallKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let winterFrost = (defaults.object(forKey: WinterPreferences.frostKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let winterCap = (defaults.object(forKey: WinterPreferences.snowCapKey) as? Bool) ?? WinterPreferences.defaultEnabled
        let hasWinter = winterSnow || winterFrost || winterCap

        return [
            ListeningFunBadge(
                id: "night-owl", icon: "🌙", name: "深夜电台主",
                desc: "在 22:00 至凌晨 05:00 累计聆听达到 10 小时",
                progress: min(1.0, nightHours / 10.0),
                detail: String(format: "%.1f / 10 h", nightHours),
                unlocked: nightHours >= 10.0
            ),
            ListeningFunBadge(
                id: "ear-guardian", icon: "🛡️", name: "护耳卫士",
                desc: "平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%",
                progress: quietGuard ? 1.0 : min(0.92, totalHours / 5.0 * 0.5 + (hasAvgDb && stats.avgDb < 75.0 ? 0.42 : 0.1)),
                detail: hasAvgDb ? String(format: "%.1f dB", stats.avgDb) : "—",
                unlocked: quietGuard
            ),
            ListeningFunBadge(
                id: "multi-rig", icon: "🎧", name: "多修玩家",
                desc: "报告中至少累计使用 3 款不同的耳机或音频设备",
                progress: min(1.0, Double(deviceCount) / 3.0),
                detail: "\(deviceCount) / 3",
                unlocked: deviceCount >= 3
            ),
            ListeningFunBadge(
                id: "streak-14", icon: "📆", name: "全勤听友",
                desc: "最长连续打卡聆听达到 14 天及以上",
                progress: min(1.0, Double(streakDays) / 14.0),
                detail: "\(streakDays) / 14",
                unlocked: streakDays >= 14
            ),
            ListeningFunBadge(
                id: "club-100", icon: "🏔️", name: "百小时俱乐部",
                desc: "累计有效聆听时长突破 100 小时",
                progress: min(1.0, totalHours / 100.0),
                detail: "\(Int(totalHours.rounded())) / 100 h",
                unlocked: totalHours >= 100.0
            ),
            ListeningFunBadge(
                id: "hall-1000", icon: "👑", name: "千小时殿堂",
                desc: "累计有效聆听时长突破 1,000 小时",
                progress: min(1.0, totalHours / 1000.0),
                detail: "\(Int(totalHours.rounded())) / 1,000 h",
                unlocked: totalHours >= 1000.0
            ),
            ListeningFunBadge(
                id: "marathon", icon: "⚡", name: "马拉松听众",
                desc: "单次连续佩戴聆听最长达到 3 小时",
                progress: min(1.0, longestHours / 3.0),
                detail: String(format: "%.1f / 3 h", longestHours),
                unlocked: longestHours >= 3.0
            ),
            ListeningFunBadge(
                id: "weekend-hifi", icon: "☕", name: "周末发烧友",
                desc: "周末日均聆听时长比工作日高出 15% 以上",
                progress: weekendBoost ? 1.0 : 0.45,
                detail: L10n.text(weekendBoost ? "已达成" : "差一点"),
                unlocked: weekendBoost
            ),
            ListeningFunBadge(
                id: "early-bird", icon: "🎵", name: "清晨醒耳派",
                desc: "在早间 06:00 至 09:00 累计聆听达到 5 小时",
                progress: min(1.0, morningHours / 5.0),
                detail: String(format: "%.1f / 5 h", morningHours),
                unlocked: morningHours >= 5.0
            ),
            ListeningFunBadge(
                id: "bass-thunder", icon: "🔥", name: "澎湃声浪",
                desc: "累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）",
                progress: min(1.0, loudHours / 5.0),
                detail: String(format: "%.1f / 5 h", loudHours),
                unlocked: loudHours >= 5.0
            ),
            ListeningFunBadge(
                id: "care-master", icon: "✨", name: "设备管家",
                desc: "在耳机工具完成一次除尘护理打卡或听音实验",
                progress: (hasCare || hasLab) ? 1.0 : 0.0,
                detail: L10n.text((hasCare || hasLab) ? "已完成" : "待体验"),
                unlocked: hasCare || hasLab
            ),
            ListeningFunBadge(
                id: "winter-warm", icon: "❄️", name: "冬夜暖耳",
                desc: "开启任意冬日氛围特效并细读你的聆听报告",
                progress: hasWinter ? 1.0 : 0.0,
                detail: L10n.text(hasWinter ? "氛围满格" : "去配色开启"),
                unlocked: hasWinter
            ),
        ]
    }
}

/// 完整 6 项生活刻度「聆听时光机」+ 趣味金句 + WHO 暴露负荷卡片（全 Apple 端共享）。
struct ListeningTimeMachineCard: View {
    let stats: DeviceStats
    let anchor: Date
    let deviceCount: Int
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

        let unlockedCount = ListeningFunBadge.compute(stats: stats, deviceCount: deviceCount).filter(\.unlocked).count
        let quote = hours >= 100
            ? L10n.format("累计听了 %@ 张专辑，相当于绕飞跨洋航线 %@ 趟", albums.formatted(.number.locale(locale)), String(format: "%.1f", flights))
            : L10n.format("已循环约 %@ 张黑胶专辑 · 解锁 %lld 枚聆听勋章", albums.formatted(.number.locale(locale)), Int64(unlockedCount))

        let avgDb = stats.measuredSeconds > 0 ? stats.avgDb : 65.0
        let weeklyBudgetHours = 40.0 * pow(2.0, (80.0 - avgDb) / 3.0)
        let cal = StatsEngine().calendar
        let spanStart = min(stats.first ?? anchor, anchor)
        let spanEnd = max(anchor, spanStart.addingTimeInterval(86400))
        let spanDays = max(1, (cal.dateComponents([.day], from: spanStart, to: spanEnd).day ?? 0) + 1)
        let weeklyActualHours = hours / max(1.0, Double(spanDays) / 7.0)
        let whoUsage = min(1.0, weeklyActualHours / max(0.5, weeklyBudgetHours))
        let whoColor: Color = whoUsage >= 0.85 ? .red : (whoUsage >= 0.55 ? .orange : .green)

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
                    Text(whoUsage, format: .percent.precision(.fractionLength(0)))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(whoColor)
                }
                ProgressView(value: max(0.04, whoUsage))
                    .tint(whoColor)
                Text(L10n.text(whoUsage >= 0.85 ? "本周或当前周期暴露负荷偏高，建议适度降低音量。" : "基于 WHO 模型的平均声暴露负荷处于安全范围。"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// 12 枚全彩「聆听成就勋章墙」（支持 全部 / 已解锁 / 待解锁 筛选、进度条与点击查看详情）。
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
    @State private var filter: FilterMode = .all
    @State private var selectedId: String?

    var body: some View {
        let all = ListeningFunBadge.compute(stats: stats, deviceCount: deviceCount)
        let unlockedCount = all.filter(\.unlocked).count
        let visible = all.filter { badge in
            switch filter {
            case .all: return true
            case .unlocked: return badge.unlocked
            case .locked: return !badge.unlocked
            }
        }
        let selected = all.first { $0.id == selectedId }
        let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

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

            if visible.isEmpty {
                Text(L10n.text("当前筛选下没有徽章。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            } else {
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(visible) { badge in
                        let isSelected = selectedId == badge.id
                        Button {
                            selectedId = isSelected ? nil : badge.id
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Text(badge.icon)
                                        .font(.title3)
                                        .opacity(badge.unlocked ? 1.0 : 0.45)
                                    Text(L10n.text(badge.name))
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(badge.unlocked ? .primary : .secondary)
                                        .lineLimit(1)
                                }
                                Text(badge.detail)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                ProgressView(value: badge.progress)
                                    .tint(badge.unlocked ? Color.accentColor : Color.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(
                                (badge.unlocked ? Color.accentColor.opacity(0.11) : Color.primary.opacity(0.04)),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? Color.accentColor : (badge.unlocked ? Color.accentColor.opacity(0.32) : Color.primary.opacity(0.08)),
                                        lineWidth: isSelected ? 1.5 : 0.8
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if let selected {
                Text("\(selected.icon) \(L10n.text(selected.name)) · \(L10n.text(selected.desc))（\(selected.detail)）")
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}
