import SwiftUI

struct StatsTabView: View {
    enum Win: String, CaseIterable, Identifiable {
        case week = "周"
        case month = "月"
        case year = "年"
        case all = "总共"
        var id: String { rawValue }
    }

    private struct DayRef: Identifiable {
        let key: String
        let library: LibraryStats
        var id: String { key }
    }

    let combined: DeviceStats?
    let devices: [DeviceStats]
    let onRefresh: () async -> Void
    @State private var win: Win = .week
    @State private var dayToShow: DayRef? = nil

    private var cal: Calendar { Calendar(identifier: .gregorian) }

    var body: some View {
        ListeningPage(onRefresh: onRefresh) {
            ListeningHeading(title: "聆听统计")
            if let combined {
                content(combined)
            } else {
                ListeningEmptyState(title: "暂无统计", symbol: "chart.bar")
            }
        }
        .fullScreenCover(item: $dayToShow) { ref in
            DayDetailView(library: ref.library, dayKey: ref.key)
        }
    }

    // MARK: - Window plumbing

    private func windowDays(_ lib: LibraryStats) -> [String] {
        let allKeys = lib.dailyTotals.keys.sorted()
        guard let lastKey = allKeys.last,
              let lastDay = Fmt.keyFmt.date(from: lastKey) else { return [] }
        switch win {
        case .all:
            return allKeys
        case .week, .month, .year:
            let n = win == .week ? 7 : (win == .month ? 30 : 365)
            return (0..<n).map { i in
                Fmt.dayKey(cal.date(byAdding: .day, value: i - (n - 1), to: lastDay)!)
            }
        }
    }

    private struct Agg {
        var total = 0.0
        var energy = 0.0
        var sessions: [SessionInfo] = []
        var avgDb: Double? {
            total > 0 && energy > 0 ? 10 * log10(energy / total) : nil
        }
        var avgSession: Double {
            sessions.isEmpty ? 0 : sessions.reduce(0) { $0 + $1.duration } / Double(sessions.count)
        }
        var longest: SessionInfo? { sessions.max(by: { $0.duration < $1.duration }) }
    }

    private func aggregate(_ lib: LibraryStats, days: [String]) -> Agg {
        var agg = Agg()
        for k in days {
            agg.total += lib.dailyTotals[k] ?? 0
            agg.energy += lib.dailyEnergy[k] ?? 0
            agg.sessions += lib.dailySessions[k] ?? []
        }
        return agg
    }

    private func rangeLabel(_ days: [String]) -> String {
        guard let first = days.first, let last = days.last else { return "" }
        func md(_ key: String) -> String {
            let p = key.split(separator: "-")
            guard p.count == 3, let m = Int(p[1]), let d = Int(p[2]) else { return key }
            return "\(m).\(d)"
        }
        if win == .year || win == .all {
            return "\(Fmt.prettyMonth(String(first.prefix(7)))) – \(Fmt.prettyMonth(String(last.prefix(7))))"
        }
        return "\(md(first)) – \(md(last))"
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ c: DeviceStats) -> some View {
        let days = windowDays(c.library)
        let agg = aggregate(c.library, days: days)

        Picker("周期", selection: $win) {
            ForEach(Win.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        DurationPanel(title: "累计聆听", seconds: agg.total, symbol: "waveform", detail: rangeLabel(days))
        overviewCard(agg: agg, dayCount: days.count)
        if win == .week || win == .month {
            ListeningCalendar(days: days, totals: c.library.dailyTotals) { key in
                dayToShow = DayRef(key: key, library: c.library)
            }
            dayListCard(c, days: days)
        } else {
            barsCard(c, days: days)
        }
        favoriteCard(days: days)
        recordsCard(c)
        chartsCard(c)
        volumeCard(c)
    }

    private func favoriteCard(days: [String]) -> some View {
        let favorite = devices
            .map { device in
                (device: device, total: days.reduce(0) { $0 + (device.library.dailyTotals[$1] ?? 0) })
            }
            .max(by: { $0.total < $1.total })

        return Group {
            if let favorite, favorite.total > 0 {
                DurationPanel(title: "本周期最常用", seconds: favorite.total,
                              symbol: Fmt.symbol(for: favorite.device.displayName),
                              detail: favorite.device.displayName)
            }
        }
    }

    private func overviewCard(agg: Agg, dayCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ListeningMetrics(values: [
                ("佩戴次数", "\(agg.sessions.count) 次"),
                ("日均时长", Fmt.hm(agg.total / Double(max(dayCount, 1)))),
                ("最长一次", agg.longest.map { Fmt.hm($0.duration) } ?? "—"),
                ("平均每次", Fmt.hm(agg.avgSession)),
                ("平均音量", agg.avgDb.map { String(format: "%.1f dB", $0) } ?? "—")
            ])
            if let longest = agg.longest {
                Text("最长一次：\(Fmt.date(longest.start)) · \(longest.deviceName)")
                    .font(.caption).foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
    }

    private func barsCard(_ c: DeviceStats, days: [String]) -> some View {
        var byMonth: [String: Double] = [:]
        for key in days {
            byMonth[String(key.prefix(7)), default: 0] += c.library.dailyTotals[key] ?? 0
        }
        let data = byMonth.keys.sorted().map { (label: String($0.dropFirst(2)), seconds: byMonth[$0] ?? 0) }
        return VStack(alignment: .leading, spacing: 14) {
            Text("每月时长").font(.headline)
            ScrollView(.horizontal) {
                ListeningBars(data: data, height: 90, minimumBarWidth: 38)
            }
        }
        .listeningPanel()
    }

    private func dayListCard(_ c: DeviceStats, days: [String]) -> some View {
        let rows = days.reversed().filter { (c.library.dailyTotals[$0] ?? 0) > 0 }
        return VStack(alignment: .leading, spacing: 4) {
            Text("每日明细").font(.headline)
            if rows.isEmpty {
                Text("这个周期还没有记录").font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            ForEach(rows, id: \.self) { key in
                Button {
                    dayToShow = DayRef(key: key, library: c.library)
                } label: {
                    HStack {
                        Text(Fmt.prettyDay(key)).font(.subheadline)
                        Spacer(minLength: 4)
                        Text("\(c.library.dailySessions[key]?.count ?? 0) 次")
                            .font(.caption).foregroundStyle(ListeningTheme.secondary)
                        Text(Fmt.hm(c.library.dailyTotals[key] ?? 0))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.text)
                        Image(systemName: "chevron.right").font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary).accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .listeningPanel()
    }

    private func recordsCard(_ c: DeviceStats) -> some View {
        let lib = c.library
        return VStack(alignment: .leading, spacing: 4) {
            Text("个人记录").font(.headline).padding(.bottom, 4)
            if let d = lib.longestDay {
                ListeningRecord(title: "单日最长", value: Fmt.hm(d.seconds), detail: Fmt.prettyDay(d.day))
            }
            if let s = lib.longestSession {
                ListeningRecord(title: "单次最长", value: Fmt.hm(s.duration),
                                detail: "\(Fmt.date(s.start)) · \(s.deviceName)")
            }
            if let st = lib.longestStreak {
                ListeningRecord(title: "最长连续使用", value: "\(st.days) 天",
                                detail: "\(Fmt.prettyDay(st.from)) ～ \(Fmt.prettyDay(st.to))")
            }
            if let m = lib.bestMonth {
                ListeningRecord(title: "单月最高", value: Fmt.hm(m.seconds), detail: Fmt.prettyMonth(m.month))
            }
            if let top = devices.first {
                ListeningRecord(title: "最常用耳机", value: top.displayName, detail: Fmt.hm(top.totalSeconds))
            }
        }
        .listeningPanel()
    }

    private func chartsCard(_ c: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("24 小时分布").font(.headline)
            HourlyRing(hourly: c.library.hourlyTotals)
                .frame(maxWidth: .infinity)
            HourlyBars(hourly: c.library.hourlyTotals, height: 48)
        }
        .listeningPanel()
    }

    private func volumeCard(_ c: DeviceStats) -> some View {
        let buckets = c.library.volumeBuckets
        let maxSec = max(buckets.map(\.seconds).max() ?? 1, 1)
        let total = buckets.reduce(0) { $0 + $1.seconds }
        return VStack(alignment: .leading, spacing: 10) {
            Text("音量分布").font(.headline)
            ForEach(Array(buckets.enumerated()), id: \.offset) { index, bucket in
                let percent = total > 0 ? String(format: "%.0f%%", bucket.seconds / total * 100) : "0%"
                HStack(spacing: 10) {
                    Text(bucket.label).font(.caption.monospacedDigit())
                        .foregroundStyle(ListeningTheme.secondary)
                        .frame(minWidth: 52, alignment: .leading)
                    ProgressView(value: bucket.seconds / maxSec)
                        .tint(index >= 3 ? ListeningTheme.warning : ListeningTheme.accent)
                        .accessibilityHidden(true)
                    Text(percent).font(.caption.monospacedDigit())
                        .foregroundStyle(ListeningTheme.secondary)
                        .frame(minWidth: 36, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .listeningPanel()
    }
}

private struct ListeningCalendar: View {
    let days: [String]
    let totals: [String: Double]
    let onSelect: (String) -> Void

    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        let first = days.first.flatMap { Fmt.keyFmt.date(from: $0) }
        let weekday = first.map { Calendar(identifier: .gregorian).component(.weekday, from: $0) } ?? 2
        let leading = (weekday + 5) % 7
        let peak = max(days.map { totals[$0, default: 0] }.max() ?? 0, 1)

        VStack(alignment: .leading, spacing: 12) {
            Text("聆听日历").font(.headline)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day).font(.caption2).foregroundStyle(ListeningTheme.secondary)
                        .accessibilityHidden(true)
                }
                ForEach(0..<leading, id: \.self) { _ in
                    Color.clear.frame(height: 44).accessibilityHidden(true)
                }
                ForEach(days, id: \.self) { day in
                    let seconds = totals[day, default: 0]
                    if seconds > 0 {
                        Button { onSelect(day) } label: {
                            cell(day, intensity: seconds / peak)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Fmt.prettyDay(day))
                        .accessibilityValue(Fmt.hm(seconds))
                    } else {
                        cell(day, intensity: 0)
                            .accessibilityLabel(Fmt.prettyDay(day))
                            .accessibilityValue("无聆听记录")
                    }
                }
            }
            HStack(spacing: 6) {
                Spacer()
                Text("少")
                ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { ratio in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(fill(intensity: ratio))
                        .frame(width: 12, height: 12)
                }
                Text("多")
            }
            .font(.caption2)
            .foregroundStyle(ListeningTheme.secondary)
            .accessibilityHidden(true)
        }
        .listeningPanel()
    }

    private func cell(_ day: String, intensity: Double) -> some View {
        Text(String(Int(day.suffix(2)) ?? 0))
            .font(.caption.monospacedDigit().weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(intensity > 0.5 ? ListeningTheme.surface : ListeningTheme.text)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(fill(intensity: intensity), in: RoundedRectangle(cornerRadius: 7))
    }

    private func fill(intensity: Double) -> Color {
        switch intensity {
        case 0: return ListeningTheme.background
        case ...0.25: return ListeningTheme.accentFill
        case ...0.5: return ListeningTheme.accent.opacity(0.28)
        case ...0.75: return ListeningTheme.calendarHigh
        default: return ListeningTheme.accent
        }
    }
}

// MARK: - Day detail

struct DayDetailView: View {
    let library: LibraryStats
    let dayKey: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let sessions = library.dailySessions[dayKey] ?? []
        NavigationStack {
            ListeningPage {
                DurationPanel(title: "聆听时长", seconds: library.dailyTotals[dayKey] ?? 0,
                              symbol: "waveform", detail: "共 \(sessions.count) 次佩戴")
                if let db = library.avgDb(onDay: dayKey) {
                    VolumeBadge(avgDb: db).listeningPanel()
                }
                Text("每次佩戴").font(.headline)
                if sessions.isEmpty {
                    Text("这一天没有单次记录").font(.footnote).foregroundStyle(ListeningTheme.secondary)
                }
                ForEach(Array(sessions.enumerated()), id: \.offset) { _, session in
                    ListeningRecord(title: "\(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                    value: Fmt.hm(session.duration), detail: session.deviceName)
                        .listeningPanel(padding: 12)
                }
            }
            .navigationTitle(Fmt.prettyDay(dayKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(ListeningTheme.surface, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("关闭")
                }
            }
        }
    }
}
