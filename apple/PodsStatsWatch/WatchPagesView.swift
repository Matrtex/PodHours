// Apple Watch 独立多视图页面：今日（概览/小时/设备）、近 7 天（4 视图）与耳机（7/30/全部）。

import SwiftUI

struct WatchTodayPage: View {
    let snapshot: ListeningSnapshot?
    let now: Date
    let language: String
    let accent: Color
    let highlight: Color

    private var locale: Locale { Locale(identifier: language) }
    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            if let snapshot, snapshot.includesToday(now) {
                Section(t("今日概览")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(watchFormatDuration(snapshot.todaySeconds, locale: locale))
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(highlight)
                        HStack(spacing: 10) {
                            Label("\(snapshot.sessions)", systemImage: "play.circle")
                            // 仅展示严格属于今日的实测能量平均音量，不再拿全周期均值冒充今日音量。
                            if let db = snapshot.todayAvgDb, db > 0 {
                                Label("\(Int(db.rounded())) dB", systemImage: "speaker.wave.2")
                            }
                        }
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                    }
                    if let goal = snapshot.dailyGoalMinutes, goal > 0 {
                        let target = Double(goal) * 60
                        ProgressView(value: min(snapshot.todaySeconds, target), total: target) {
                            Text(t("每日时长目标")).font(.caption2)
                        }
                        .tint(highlight)
                    }
                }
                .privacySensitive()

                Section(t("按小时分布")) {
                    WatchMiniBarStrip(values: snapshot.hourlySeconds, tint: accent, highlight: highlight)
                        .frame(height: 44)
                        .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                }
                .privacySensitive()

                let todayDevices = (snapshot.headphones ?? []).filter { $0.todaySeconds > 0 }
                    .sorted { $0.todaySeconds > $1.todaySeconds }
                if !todayDevices.isEmpty {
                    Section(t("今日用过的耳机")) {
                        ForEach(todayDevices) { device in
                            HStack {
                                Label(device.name, systemImage: device.iconName ?? "headphones")
                                    .font(.caption)
                                    .lineLimit(1)
                                Spacer()
                                Text(watchFormatDuration(device.todaySeconds, locale: locale))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(highlight)
                            }
                        }
                    }
                    .privacySensitive()
                }
            } else {
                Label(ListeningWidgetCopy(language: language).refresh, systemImage: "iphone")
                    .font(.footnote)
            }
        }
        .navigationTitle(t("今日"))
    }
}

struct WatchWeekPage: View {
    let snapshot: ListeningSnapshot?
    let now: Date
    let language: String
    let accent: Color
    let highlight: Color

    @State private var subView = 0

    private var locale: Locale { Locale(identifier: language) }
    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    /// 计算能量与时长加权的 7 天平均分贝（优先采用快照直出字段，兼容旧快照时用每日时长加权声能兜底）。
    private func weightedWeekAvgDb(_ snapshot: ListeningSnapshot) -> Double? {
        if let exact = snapshot.weekAvgDb, exact > 0, exact.isFinite {
            return exact
        }
        guard let dbSeries = snapshot.dailyAvgDb, !dbSeries.isEmpty else { return nil }
        let daily = snapshot.dailySeconds
        var totalEnergy = 0.0
        var totalWeight = 0.0
        for (idx, db) in dbSeries.enumerated() where db > 0 && db.isFinite {
            let seconds = idx < daily.count && daily[idx] > 0 ? daily[idx] : 1.0
            totalEnergy += seconds * pow(10.0, db / 10.0)
            totalWeight += seconds
        }
        guard totalWeight > 0 else { return nil }
        return 10.0 * log10(totalEnergy / totalWeight)
    }

    var body: some View {
        List {
            if let snapshot, !snapshot.dailySeconds.isEmpty {
                let isCurrent = snapshot.includesToday(now)
                let weekTotal = snapshot.dailySeconds.reduce(0, +)
                let activeDays = snapshot.dailySeconds.filter { $0 > 0 }.count
                let dbSeries = snapshot.dailyAvgDb ?? []

                if !isCurrent {
                    let dateText = snapshot.day.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
                    Label(String(format: t("统计截至 %@（非实时近 7 天）"), locale: locale, dateText),
                          systemImage: "clock.badge.exclamationmark")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }

                Picker(t("视图"), selection: $subView) {
                    Text(t("概览")).tag(0)
                    Text(t("时长走势")).tag(1)
                    Text(t("音量走势")).tag(2)
                    Text(t("本周耳机")).tag(3)
                }

                if subView == 0 {
                    Section(t("一周概览")) {
                        watchMetricRow(t("近 7 天总计"), watchFormatDuration(weekTotal, locale: locale), color: highlight)
                        watchMetricRow(t("日均时长"), watchFormatDuration(weekTotal / 7.0, locale: locale), color: accent)
                        watchMetricRow(t("活跃天数"), "\(activeDays) / 7", color: .primary)
                    }
                    .privacySensitive()
                } else if subView == 1 {
                    Section(t("佩戴时长走势")) {
                        WatchMiniBarStrip(values: snapshot.dailySeconds, tint: accent, highlight: highlight)
                            .frame(height: 56)
                        Text(watchFormatDuration(weekTotal, locale: locale))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(highlight)
                    }
                    .privacySensitive()
                } else if subView == 2 {
                    Section(t("音量走势")) {
                        if dbSeries.contains(where: { $0 > 0 }), let weightedAvg = weightedWeekAvgDb(snapshot) {
                            WatchMiniBarStrip(values: dbSeries, tint: .orange, highlight: .yellow)
                                .frame(height: 56)
                            Text(String(format: "%.1f dB(A)", weightedAvg))
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.orange)
                        } else {
                            Text(t("暂无音量走势数据")).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .privacySensitive()
                } else {
                    Section(t("本周耳机")) {
                        let list = (snapshot.headphones ?? [])
                            .map { ($0, ($0.dailySeconds ?? []).reduce(0, +)) }
                            .filter { $0.1 > 0 }
                            .sorted { $0.1 > $1.1 }
                        if list.isEmpty {
                            Text(t("本周暂无耳机记录")).font(.caption2).foregroundStyle(.secondary)
                        } else {
                            ForEach(list, id: \.0.id) { device, sec in
                                HStack {
                                    Text(device.name).font(.caption).lineLimit(1)
                                    Spacer()
                                    Text(watchFormatDuration(sec, locale: locale))
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(highlight)
                                }
                            }
                        }
                    }
                    .privacySensitive()
                }
            } else {
                Label(ListeningWidgetCopy(language: language).refresh, systemImage: "chart.bar")
                    .font(.footnote)
            }
        }
        .navigationTitle(t("近 7 天"))
    }

    private func watchMetricRow(_ label: String, _ value: String, color: Color) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(color)
        }
    }
}

struct WatchDevicesPage: View {
    let snapshot: ListeningSnapshot?
    let now: Date
    let language: String
    let highlight: Color

    @State private var scope = 0 // 0: 近7天, 1: 近30天, 2: 总共

    private var locale: Locale { Locale(identifier: language) }
    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            if let snapshot, !snapshot.includesToday(now) {
                let dateText = snapshot.day.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
                Label(String(format: t("统计截至 %@"), locale: locale, dateText), systemImage: "clock")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }

            Picker(t("范围"), selection: $scope) {
                Text(t("近 7 天")).tag(0)
                Text(t("近 30 天")).tag(1)
                Text(t("总共")).tag(2)
            }

            if scope == 2, let days = snapshot?.coverageDays {
                Text(String(format: t("当前数据覆盖范围：近 %lld 天"), locale: locale, Int64(days)))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let snapshot, let list = snapshot.headphones, !list.isEmpty {
                let rows: [(ListeningSnapshot.Headphone, Double?)] = list.map { device in
                    let sec: Double?
                    switch scope {
                    case 0:
                        sec = device.dailySeconds.map { $0.reduce(0, +) }
                    case 1:
                        // 近 30 天严格取滚动 30 天字段，不再用自然月或 7 天数据替代。
                        sec = device.last30DaysSeconds
                    default:
                        sec = device.totalSeconds
                    }
                    return (device, sec)
                }.sorted { ($0.1 ?? -1) > ($1.1 ?? -1) }

                Section {
                    ForEach(rows, id: \.0.id) { device, sec in
                        HStack(spacing: 8) {
                            Image(systemName: device.iconName ?? "headphones")
                                .font(.caption)
                                .foregroundStyle(highlight)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(device.name).font(.caption.weight(.semibold)).lineLimit(1)
                                Text(sec.map { watchFormatDuration($0, locale: locale) } ?? "—")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    if let totalCount = snapshot.totalHeadphoneCount, totalCount > list.count {
                        Text(String(format: t("仅显示前 %lld 台设备（共 %lld 台）"),
                                    locale: locale, Int64(list.count), Int64(totalCount)))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .privacySensitive()
            } else {
                Text(t("暂无耳机记录")).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(t("耳机"))
    }
}

struct WatchMiniBarStrip: View {
    let values: [Double]
    let tint: Color
    let highlight: Color

    var body: some View {
        let peak = max(1.0, values.max() ?? 1.0)
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(Array(values.enumerated()), id: \.offset) { idx, val in
                let isLast = idx == values.count - 1
                Capsule()
                    .fill((isLast ? highlight : tint).opacity(val > 0 ? 0.95 : 0.20))
                    .frame(height: max(3, 42 * CGFloat(val / peak)))
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

func watchFormatDuration(_ seconds: Double, locale: Locale) -> String {
    let formatter = DateComponentsFormatter()
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = locale
    formatter.calendar = calendar
    formatter.allowedUnits = seconds < 60 ? [.second] : [.hour, .minute]
    formatter.unitsStyle = .abbreviated
    return formatter.string(from: seconds) ?? "—"
}
