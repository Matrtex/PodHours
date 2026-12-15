// 设备整理合并视图、单副耳机详情页（含退役、价格、电量历史与收听起止记录）及添加外观设备弹窗。

import SwiftUI

// MARK: - 设备整理与合并视图

struct DeviceOrganizationView: View {
    let devices: [DeviceStats]
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @State private var recovery: DeviceStats?

    var body: some View {
        NavigationStack {
            List(devices) { device in
                VStack(alignment: .leading, spacing: 8) {
                    Text(preferences.name(for: device)).font(.headline)
                    if preferences.hidden.contains(device.id) {
                        Button(L10n.text("恢复显示")) { recovery = device }
                    } else if let group = devices.first(where: { $0.id == preferences.groups[device.id] }) {
                        Text(L10n.format("已合并至 %@", preferences.name(for: group))).font(.footnote)
                        Button(L10n.text("取消合并")) { preferences.separate(device) }
                    } else {
                        Menu {
                            ForEach(devices.filter { $0.id != device.id && preferences.groups[$0.id] == nil && !preferences.hidden.contains($0.id) }) { destination in
                                Button(preferences.name(for: destination)) { preferences.merge(device, into: destination) }
                            }
                        } label: { Label(L10n.text("合并到设备"), systemImage: "arrow.triangle.merge") }
                        Button(L10n.text("隐藏设备")) { preferences.setHidden(true, device: device) }
                    }
                }
                .buttonStyle(.borderless)
            }
            .navigationTitle(L10n.text("整理设备"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("关闭"))
                }
            }
            .confirmationDialog(L10n.text("恢复显示"), isPresented: Binding(
                get: { recovery != nil }, set: { if !$0 { recovery = nil } }
            ), presenting: recovery) { device in
                Button(L10n.text("恢复显示")) { preferences.setHidden(false, device: device) }
            }
        }
    }
}

// MARK: - 单个耳机设备详情视图

struct DeviceDetailView: View {
    let device: DeviceStats
    let total: Double
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.allowsManualSession) private var allowsManualSession
    @ObservedObject private var portfolio = DevicePortfolioStore.shared
    @State private var showingCatalog = false
    @State private var showingProduct = false
    @State private var editingName = false
    @State private var customName = ""
    @State private var sharing = false
    @State private var editingCollection = false
    @State private var collection = ""
    @State private var editingPrice = false
    @State private var showingManualSession = false

    var body: some View {
        ListeningPage {
            let share = total > 0 ? device.totalSeconds / total * 100 : 0
            DurationPanel(title: L10n.text("累计聆听"), seconds: device.totalSeconds,
                          symbol: Fmt.symbol(for: preferences.model(for: device) ?? device.displayName),
                          detail: L10n.format("占各耳机时长之和 %@", String(format: "%.0f%%", share)))
            ListeningColumns {
                deviceControls
            } trailing: {
                VStack(alignment: .leading, spacing: 16) {
                    statisticsCard
                    recordsCard
                }
            }
            ListeningColumns {
                monthlyCard
            } trailing: {
                hourlyCard
            }
            batteryHistoryCard
            recentSessionsCard
        }
        .navigationTitle(preferences.name(for: device))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .listeningBarBackground(for: .navigationBar)
        .listeningBarBackground(for: .tabBar)
        .alert(L10n.text("设备分组"), isPresented: $editingCollection) {
            TextField(L10n.text("分组名称"), text: $collection)
            Button(L10n.text("保存")) { preferences.setCollection(collection, device: device) }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .alert(L10n.text("修改设备名称"), isPresented: $editingName) {
            TextField(L10n.text("设备名称"), text: $customName)
            Button(L10n.text("保存")) { preferences.rename(customName, device: device) }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .sheet(isPresented: $sharing) {
            ShareReportView(report: device, title: preferences.name(for: device), lifetime: device,
                            heading: "耳机档案")
        }
        .sheet(isPresented: $showingCatalog) {
            HeadphoneDirectoryView(modelOverride: preferences.modelOverride(for: device)) { model in
                preferences.setModel(model, for: device)
                showingCatalog = false
            }
        }
        .sheet(isPresented: $showingProduct) {
            HeadphoneProductView(device: device)
        }
        .sheet(isPresented: $editingPrice) {
            DevicePriceEditorSheet(
                device: device,
                displayName: preferences.name(for: device),
                modelName: preferences.model(for: device) ?? device.model
            )
        }
        .sheet(isPresented: $showingManualSession) {
            if allowsManualSession {
                ManualSessionSheet(devices: [device], defaultDevice: device)
            }
        }
    }

    private var deviceControls: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { showingProduct = true } label: {
                HStack(spacing: 12) {
                    HeadphoneIcon(device: device, model: preferences.model(for: device), size: 36, appearance: preferences.appearance(device))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(preferences.name(for: device))
                            .font(.headline)
                            .foregroundStyle(ListeningTheme.text)
                        if !device.subtitle.isEmpty {
                            Text(device.subtitle)
                                .font(.caption)
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "info.circle").foregroundStyle(ListeningTheme.accent)
                }
                .padding(.bottom, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(L10n.text("产品资料"))
            ListeningSettingsDivider()
            deviceActionRow("修改设备名称", symbol: "pencil") {
                customName = preferences.name(for: device)
                editingName = true
            }
            ListeningSettingsDivider()
            deviceActionRow(
                "选择耳机型号",
                symbol: "slider.horizontal.3",
                detail: preferences.modelOverride(for: device) == HeadphoneCatalog.unknownModel ? L10n.text("未知型号") : nil
            ) {
                showingCatalog = true
            }
            ListeningSettingsDivider()
            let currentCollection = preferences.collection(device)
            deviceActionRow(
                "设备分组",
                symbol: "folder",
                detail: currentCollection.isEmpty ? nil : currentCollection
            ) {
                collection = currentCollection
                editingCollection = true
            }
            ListeningSettingsDivider()
            ListeningGlassMenuPicker(
                title: L10n.text("设备配色"),
                selection: Binding(
                    get: { preferences.appearance(device) },
                    set: { preferences.setAppearance($0, device: device) }
                ),
                options: DeviceColor.allCases
            ) { $0.title }
            ListeningSettingsDivider()
            let priceText = portfolio.price(for: device.id).map { $0.currency.formatted($0.amount) }
                ?? L10n.text("未填写")
            deviceActionRow("购入价格", symbol: "banknote", detail: priceText) {
                editingPrice = true
            }
            ListeningSettingsDivider()
            ListeningSettingsToggle(
                title: L10n.text("标记为已退役"),
                subtitle: L10n.text("退役后自动折叠收纳，历史聆听记录完整保留"),
                isOn: Binding(
                    get: { portfolio.isRetired(device.id) },
                    set: { portfolio.setRetired($0, for: device.id) }
                )
            )
            ListeningSettingsDivider()
            VStack(spacing: 10) {
                if allowsManualSession {
                    Button { showingManualSession = true } label: {
                        Label(L10n.text("手动补记此耳机佩戴"), systemImage: "plus.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle()
                }

                Button { showingProduct = true } label: {
                    Label(L10n.text("编辑设备图片与参数"), systemImage: "photo.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()

                Button {
                    showReport(device)
                } label: {
                    Label(L10n.text("查看设备报告"), systemImage: "chart.line.uptrend.xyaxis")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle(prominent: true)
                .tint(ListeningTheme.mint)

                Button { sharing = true } label: {
                    Label(L10n.text("分享耳机档案"), systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()
                .tint(ListeningTheme.rose)
            }
            .padding(.top, 12)
        }
        .listeningPanel()
    }

    private func deviceActionRow(_ title: String, symbol: String, detail: String? = nil, action: @escaping () -> Void) -> some View {
        ListeningSettingsRow {
            Button(action: action) {
                HStack(spacing: 10) {
                    Label(L10n.text(title), systemImage: symbol)
                        .foregroundStyle(ListeningTheme.text)
                    Spacer(minLength: 8)
                    if let detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                            .lineLimit(1)
                    }
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(ListeningPressStyle())
        }
    }

    private var statisticsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VolumeBadge(avgDb: device.avgDb)
            statsGrid
            if let first = device.first, let last = device.last {
                Text("\(Fmt.date(first)) ～ \(Fmt.date(last))")
                    .font(.caption).foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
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

    private var batteryHistoryCard: some View {
        let points = portfolio.batteryPoints(for: device, displayName: preferences.name(for: device))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.text("电量变化历史"), systemImage: "battery.75")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                Spacer()
                if let latest = points.last {
                    Text("\(latest.percent)%")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(latest.percent <= 20 ? ListeningTheme.rose : ListeningTheme.mint)
                }
            }
            if points.count >= 2 {
                let chartPoints = points.suffix(24).enumerated().map { idx, pt in
                    GlowTrendChart.Point(id: idx, label: Fmt.time(pt.timestamp), value: Double(pt.percent))
                }
                GlowTrendChart(points: chartPoints, tint: ListeningTheme.mint, highlight: ListeningTheme.blue, height: 76)
                Text(L10n.format("最近已记录 %lld 个电量点（标准蓝牙电池协议）", Int64(points.count)))
                    .font(.caption2)
                    .foregroundStyle(ListeningTheme.secondary)
            } else if let only = points.first {
                ListeningRecord(title: Fmt.updated(only.timestamp), value: "\(only.percent)%", detail: L10n.text("继续连接佩戴后将绘制电量变化曲线"))
            } else {
                Text(L10n.text("暂未采集到标准蓝牙电量点。连接支持标准蓝牙电池协议（GATT 0x180F）的耳机并在前台打开应用时将自动记录电量变化。"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
    }

    private var recentSessionsCard: some View {
        let sessions = device.library.dailySessions.values
            .flatMap { $0 }
            .sorted { $0.start > $1.start }
            .prefix(20)
        return Group {
            if !sessions.isEmpty {
                DisclosureGroup(L10n.format("最近收听起止记录（%lld 次）", Int64(sessions.count))) {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(sessions.enumerated()), id: \.offset) { _, session in
                            ListeningRecord(
                                title: "\(Fmt.date(session.start))  \(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                value: Fmt.hm(session.duration),
                                detail: session.deviceName
                            )
                        }
                    }
                    .padding(.top, 8)
                }
                .listeningPanel()
            }
        }
    }
}

// MARK: - 添加自定义外观设备弹窗

struct AddCustomDisplayDeviceSheet: View {
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var model = ""
    @State private var color = DeviceColor.automatic

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.text("设备信息")) {
                    TextField(L10n.text("设备名称（例如 AirPods 4）"), text: $name)
                    TextField(L10n.text("型号或品牌（可选）"), text: $model)
                    Picker(L10n.text("配色外观"), selection: $color) {
                        ForEach(DeviceColor.allCases) { Text($0.title).tag($0) }
                    }
                }
                Section {
                    Label(L10n.text("手动添加仅用于外观展示和收藏，不会生成或补造 Apple 健康聆听历史。"), systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .navigationTitle(L10n.text("添加外观设备"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("添加")) {
                        preferences.addCustomDisplayDevice(name: name, model: model, color: color)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
