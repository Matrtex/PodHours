import SwiftUI

struct DevicesView: View {
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let onRefresh: () async -> Void
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences

    var body: some View {
        NavigationStack {
            ListeningPage(onRefresh: onRefresh) {
                ListeningHeading(title: L10n.text("设备"))
                if let combined {
                    let deviceSeconds = devices.reduce(0) { $0 + $1.totalSeconds }
                    DurationPanel(title: L10n.text("耳机总佩戴时长"), seconds: combined.totalSeconds, symbol: "headphones",
                                  detail: L10n.format("%lld 副耳机 · 日均 %@", Int64(devices.count), Fmt.hm(combined.dailyAvgSeconds)))
                    ForEach(devices) { device in
                        NavigationLink {
                            DeviceDetailView(device: device, total: deviceSeconds, showReport: showReport)
                        } label: {
                            deviceCard(device, total: deviceSeconds)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ListeningEmptyState(title: L10n.text("暂无设备"))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningBarBackground(for: .tabBar)
        }
    }

    private func deviceCard(_ d: DeviceStats, total: Double) -> some View {
        let share = total > 0 ? d.totalSeconds / total : 0
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                HeadphoneIcon(device: d, model: preferences.model(for: d), size: 24)
                VStack(alignment: .leading, spacing: 4) {
                    Text(preferences.name(for: d)).font(.headline)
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
                    .accessibilityLabel(L10n.format("佩戴时长占比 %@", String(format: "%.0f%%", share * 100)))
            }
            ListeningMetrics(values: [
                (L10n.text("佩戴时长"), Fmt.hm(d.totalSeconds)),
                (L10n.text("佩戴次数"), "\(d.sessionCount)"),
                (L10n.text("日均时长"), Fmt.hm(d.dailyAvgSeconds)),
                (L10n.text("平均音量"), String(format: "%.1f dB", d.avgDb)),
                (L10n.text("活跃天数"), "\(d.activeDayCount)")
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
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences
    @State private var editingModel = false
    @State private var customModel = ""

    var body: some View {
        ListeningPage {
            let share = total > 0 ? device.totalSeconds / total * 100 : 0
            DurationPanel(title: L10n.text("累计聆听"), seconds: device.totalSeconds,
                          symbol: Fmt.symbol(for: preferences.model(for: device) ?? device.displayName),
                          detail: L10n.format("占各耳机时长之和 %@", String(format: "%.0f%%", share)))
            VStack(alignment: .leading, spacing: 12) {
                Menu {
                    Button(L10n.text("自动识别")) { preferences.setModel("", for: device) }
                    ForEach(HeadphoneModel.choices, id: \.self) { candidate in
                        Button(candidate) { preferences.setModel(candidate, for: device) }
                    }
                    Button(L10n.text("输入其他型号")) {
                        customModel = preferences.override(for: device)
                        editingModel = true
                    }
                } label: {
                    Label(preferences.model(for: device) ?? L10n.text("校正型号"), systemImage: "slider.horizontal.3")
                }
                Button {
                    showReport(device)
                } label: {
                    Label(L10n.text("查看设备报告"), systemImage: "chart.line.uptrend.xyaxis")
                }
                .listeningActionStyle()
            }
            .listeningPanel()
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
        .navigationTitle(preferences.name(for: device))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .listeningBarBackground(for: .navigationBar)
        .listeningBarBackground(for: .tabBar)
        .alert(L10n.text("输入其他型号"), isPresented: $editingModel) {
            TextField(L10n.text("型号"), text: $customModel)
            Button(L10n.text("保存")) {
                preferences.setModel(customModel.trimmingCharacters(in: .whitespacesAndNewlines), for: device)
            }
            Button(L10n.text("取消"), role: .cancel) {}
        }
    }

    private var statsGrid: some View {
        ListeningMetrics(values: [
            (L10n.text("佩戴次数"), "\(device.sessionCount)"),
            (L10n.text("平均每次"), Fmt.hm(device.avgSessionSeconds)),
            (L10n.text("最长一次"), Fmt.hm(device.longestSession)),
            (L10n.text("日均时长"), Fmt.hm(device.dailyAvgSeconds)),
            (L10n.text("活跃天数"), "\(device.activeDayCount)"),
            (L10n.text("≥80 dB 占比"), String(format: "%.0f%%", device.ge80Percent))
        ])
    }

    private var recordsCard: some View {
        let lib = device.library
        return VStack(alignment: .leading, spacing: 4) {
            Text(L10n.text("这副耳机的记录")).font(.headline).padding(.bottom, 4)
            if let d = lib.longestDay {
                ListeningRecord(title: L10n.text("单日最长"), value: Fmt.hm(d.seconds), detail: Fmt.prettyDay(d.day))
            }
            if let s = lib.longestSession {
                ListeningRecord(title: L10n.text("单次最长"), value: Fmt.hm(s.duration), detail: Fmt.date(s.start))
            }
            if let st = lib.longestStreak {
                ListeningRecord(title: L10n.text("最长连续使用"), value: "\(st.days) " + L10n.text("天"),
                                detail: "\(Fmt.prettyDay(st.from)) ～ \(Fmt.prettyDay(st.to))")
            }
            if let m = lib.bestMonth {
                ListeningRecord(title: L10n.text("单月最高"), value: Fmt.hm(m.seconds), detail: Fmt.prettyMonth(m.month))
            }
        }
        .listeningPanel()
    }

    private var monthlyCard: some View {
        let months = device.monthly.map { (label: String($0.month.dropFirst(2)), seconds: $0.seconds) }
        return VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("每月时长")).font(.headline)
            ScrollView(.horizontal) {
                ListeningBars(data: months, height: 72, minimumBarWidth: 38)
            }
        }
        .listeningPanel()
    }

    private var hourlyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("24 小时分布")).font(.headline)
            HourlyBars(hourly: device.library.hourlyTotals, height: 48)
        }
        .listeningPanel()
    }
}
