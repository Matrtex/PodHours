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
                            if let db = snapshot.avgDb, db > 0 {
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

                Section(t("按小时分布")) {
                    WatchMiniBarStrip(values: snapshot.hourlySeconds, tint: accent, highlight: highlight)
                        .frame(height: 44)
                        .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                }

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

    var body: some View {
        List {
            if let snapshot, !snapshot.dailySeconds.isEmpty {
                let weekTotal = snapshot.dailySeconds.reduce(0, +)
                let activeDays = snapshot.dailySeconds.filter { $0 > 0 }.count
                let dbSeries = snapshot.dailyAvgDb ?? []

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
                } else if subView == 1 {
                    Section(t("佩戴时长走势")) {
                        WatchMiniBarStrip(values: snapshot.dailySeconds, tint: accent, highlight: highlight)
                            .frame(height: 56)
                        Text(watchFormatDuration(weekTotal, locale: locale))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(highlight)
                    }
                } else if subView == 2 {
                    Section(t("音量走势")) {
                        if dbSeries.contains(where: { $0 > 0 }) {
                            WatchMiniBarStrip(values: dbSeries, tint: .orange, highlight: .yellow)
                                .frame(height: 56)
                            let valid = dbSeries.filter { $0 > 0 }
                            let avg = valid.reduce(0, +) / Double(max(1, valid.count))
                            Text(String(format: "%.1f dB(A)", avg))
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.orange)
                        } else {
                            Text(t("暂无音量走势数据")).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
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
    let language: String
    let highlight: Color

    @State private var scope = 0 // 0: 近7天, 1: 近30天, 2: 总共

    private var locale: Locale { Locale(identifier: language) }
    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            Picker(t("范围"), selection: $scope) {
                Text(t("近 7 天")).tag(0)
                Text(t("近 30 天")).tag(1)
                Text(t("总共")).tag(2)
            }

            if let list = snapshot?.headphones, !list.isEmpty {
                let rows: [(ListeningSnapshot.Headphone, Double)] = list.map { device in
                    let sec: Double
                    switch scope {
                    case 0: sec = (device.dailySeconds ?? []).reduce(0, +)
                    case 1: sec = device.monthSeconds ?? (device.dailySeconds ?? []).reduce(0, +)
                    default: sec = device.totalSeconds
                    }
                    return (device, sec)
                }.sorted { $0.1 > $1.1 }

                ForEach(rows, id: \.0.id) { device, sec in
                    HStack(spacing: 8) {
                        Image(systemName: device.iconName ?? "headphones")
                            .font(.caption)
                            .foregroundStyle(highlight)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(device.name).font(.caption.weight(.semibold)).lineLimit(1)
                            Text(watchFormatDuration(sec, locale: locale))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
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
