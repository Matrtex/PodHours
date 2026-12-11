import SwiftUI

struct DevicesView: View {
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let onRefresh: () async -> Void

    var body: some View {
        NavigationStack {
            ListeningPage(onRefresh: onRefresh) {
                ListeningHeading(title: "设备")
                if let combined {
                    DurationPanel(title: "耳机总佩戴时长", seconds: combined.totalSeconds, symbol: "headphones",
                                  detail: "\(devices.count) 副耳机 · 日均 \(Fmt.hm(combined.dailyAvgSeconds))")
                    ForEach(devices, id: \.displayName) { device in
                        NavigationLink {
                            DeviceDetailView(device: device, total: combined.totalSeconds)
                        } label: {
                            deviceCard(device, total: combined.totalSeconds)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ListeningEmptyState(title: "暂无设备")
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningTabBar()
        }
    }

    private func deviceCard(_ d: DeviceStats, total: Double) -> some View {
        let share = total > 0 ? d.totalSeconds / total : 0
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: Fmt.symbol(for: d.displayName))
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(ListeningTheme.accent)
                    .frame(width: 46, height: 46)
                    .background(ListeningTheme.accentFill, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(d.displayName).font(.headline)
                    if !d.subtitle.isEmpty {
                        Text(d.subtitle).font(.caption).foregroundStyle(ListeningTheme.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                    .accessibilityHidden(true)
            }
            HStack(spacing: 10) {
                ProgressView(value: share).tint(ListeningTheme.accent)
                    .accessibilityHidden(true)
                Text(String(format: "%.0f%%", share * 100))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(ListeningTheme.accent)
                    .accessibilityLabel("佩戴时长占比 \(String(format: "%.0f%%", share * 100))")
            }
            ListeningMetrics(values: [
                ("佩戴时长", Fmt.hm(d.totalSeconds)),
                ("佩戴次数", "\(d.sessionCount) 次"),
                ("日均时长", Fmt.hm(d.dailyAvgSeconds)),
                ("平均音量", String(format: "%.1f dB", d.avgDb)),
                ("活跃天数", "\(d.activeDayCount) 天")
            ])
        }
        .listeningPanel()
        .contentShape(Rectangle())
    }
}

// MARK: - Device detail

struct DeviceDetailView: View {
    let device: DeviceStats
    let total: Double

    var body: some View {
        ListeningPage {
            let share = total > 0 ? device.totalSeconds / total * 100 : 0
            DurationPanel(title: "累计聆听", seconds: device.totalSeconds,
                          symbol: Fmt.symbol(for: device.displayName),
                          detail: String(format: "占全部佩戴 %.0f%%", share))
            VStack(alignment: .leading, spacing: 12) {
                VolumeBadge(avgDb: device.avgDb)
                statsGrid
                if let first = device.first, let last = device.last {
                    Text("\(Fmt.date(first)) ～ \(Fmt.date(last))")
                        .font(.caption).foregroundStyle(ListeningTheme.secondary)
                }
            }
            .listeningPanel()
            recordsCard
            monthlyCard
            hourlyCard
        }
        .navigationTitle(device.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(ListeningTheme.surface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .listeningTabBar()
    }

    private var statsGrid: some View {
        ListeningMetrics(values: [
            ("佩戴次数", "\(device.sessionCount) 次"),
            ("平均每次", Fmt.hm(device.avgSessionSeconds)),
            ("最长一次", Fmt.hm(device.longestSession)),
            ("日均时长", Fmt.hm(device.dailyAvgSeconds)),
            ("活跃天数", "\(device.activeDayCount) 天"),
            ("≥80 dB 占比", String(format: "%.0f%%", device.ge80Percent))
        ])
    }

    private var recordsCard: some View {
        let lib = device.library
        return VStack(alignment: .leading, spacing: 4) {
            Text("这副耳机的记录").font(.headline).padding(.bottom, 4)
            if let d = lib.longestDay {
                ListeningRecord(title: "单日最长", value: Fmt.hm(d.seconds), detail: Fmt.prettyDay(d.day))
            }
            if let s = lib.longestSession {
                ListeningRecord(title: "单次最长", value: Fmt.hm(s.duration), detail: Fmt.date(s.start))
            }
            if let st = lib.longestStreak {
                ListeningRecord(title: "最长连续使用", value: "\(st.days) 天",
                                detail: "\(Fmt.prettyDay(st.from)) ～ \(Fmt.prettyDay(st.to))")
            }
            if let m = lib.bestMonth {
                ListeningRecord(title: "单月最高", value: Fmt.hm(m.seconds), detail: Fmt.prettyMonth(m.month))
            }
        }
        .listeningPanel()
    }

    private var monthlyCard: some View {
        let months = device.monthly.map { (label: String($0.month.dropFirst(2)), seconds: $0.seconds) }
        return VStack(alignment: .leading, spacing: 14) {
            Text("每月时长").font(.headline)
            ScrollView(.horizontal) {
                ListeningBars(data: months, height: 72, minimumBarWidth: 38)
            }
        }
        .listeningPanel()
    }

    private var hourlyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("24 小时分布").font(.headline)
            HourlyBars(hourly: device.library.hourlyTotals, height: 48)
        }
        .listeningPanel()
    }
}
