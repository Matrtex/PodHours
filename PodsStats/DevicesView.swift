import SwiftUI

struct DevicesView: View {
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let rawDevices: [DeviceStats]
    let anchor: Date
    let revision: Date?
    let onRefresh: () async -> Void
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("preferences.deviceSort") private var sort = DeviceSort.duration
    @State private var organizing = false
    @State private var browsingCatalog = false
    @State private var showsAudioOutput = false
    @State private var showsTools = false

    private var orderedDevices: [DeviceStats] {
        switch sort {
        case .duration: return devices.sorted { $0.totalSeconds > $1.totalSeconds }
        case .recent: return devices.sorted { ($0.last ?? .distantPast) > ($1.last ?? .distantPast) }
        case .name: return devices.sorted { preferences.name(for: $0).localizedStandardCompare(preferences.name(for: $1)) == .orderedAscending }
        }
    }

    var body: some View {
        NavigationStack {
            ListeningPage(onRefresh: onRefresh, wallpaper: .devices, maximumWidth: 1120) {
                ListeningHeading(title: L10n.text("设备")) {
                    Menu {
                        Picker(L10n.text("排序"), selection: $sort) {
                            ForEach(DeviceSort.allCases) { Text($0.title).tag($0) }
                        }
                        Button { organizing = true } label: { Label(L10n.text("整理设备"), systemImage: "square.stack") }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 40, height: 40)
                            .listeningGlassControl()
                    }
                    .accessibilityLabel(L10n.text("整理设备"))
                    .disabled(rawDevices.isEmpty)
                }
                deviceActionHub
                if let combined {
                    let deviceSeconds = devices.reduce(0) { $0 + $1.totalSeconds }
                    ListeningSummary(title: L10n.text("耳机总佩戴时长"), seconds: combined.totalSeconds,
                                     detail: L10n.format("%lld 副耳机 · 日均 %@", Int64(devices.count), Fmt.hm(combined.dailyAvgSeconds)),
                                     tint: ListeningTheme.mint)
                        .listeningSummaryPanel(ListeningTheme.mint, highlight: ListeningTheme.blue)
                    let sections = Dictionary(grouping: orderedDevices) { preferences.collection($0) }
                    ForEach(sections.keys.sorted(), id: \.self) { name in
                        if !name.isEmpty { Text(name).listeningSectionHeading() }
                        let groupedDevices = sections[name, default: []]
                        LazyVGrid(columns: deviceColumns(for: groupedDevices.count), alignment: .leading, spacing: 16) {
                            ForEach(groupedDevices) { device in
                                NavigationLink {
                                    DeviceDetailView(device: device, total: deviceSeconds, showReport: showReport)
                                } label: {
                                    deviceCard(device, total: deviceSeconds)
                                }
                                .buttonStyle(ListeningPressStyle())
                            }
                        }
                    }
                } else {
                    ListeningEmptyState(title: L10n.text("暂无设备"))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningBarBackground(for: .tabBar)
            .sheet(isPresented: $organizing) { DeviceOrganizationView(devices: rawDevices) }
            .sheet(isPresented: $browsingCatalog) { HeadphoneDirectoryView() }
            .sheet(isPresented: $showsAudioOutput) { AudioOutputView() }
            .sheet(isPresented: $showsTools) {
                NavigationStack {
                    HeadphoneChecksView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(L10n.text("关闭")) { showsTools = false }
                            }
                        }
                }
            }
        }
    }

    @ViewBuilder
    private var deviceActionHub: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2)
        LazyVGrid(columns: columns, spacing: 10) {
            Button { showsAudioOutput = true } label: {
                deviceHubTile(L10n.text("当前音频输出"), symbol: "speaker.wave.2", tint: ListeningTheme.mint, liveDot: true)
            }
            .buttonStyle(ListeningPressStyle())
            Button { showsTools = true } label: {
                deviceHubTile(L10n.text("耳机工具"), symbol: "slider.horizontal.3", tint: ListeningTheme.amber)
            }
            .buttonStyle(ListeningPressStyle())
            Button { browsingCatalog = true } label: {
                deviceHubTile(L10n.text("音频设备目录"), symbol: "books.vertical", tint: ListeningTheme.blue)
            }
            .buttonStyle(ListeningPressStyle())
            if devices.count >= 2 {
                NavigationLink {
                    DeviceComparisonView(devices: orderedDevices, anchor: anchor, revision: revision)
                } label: {
                    deviceHubTile(L10n.text("对比耳机"), symbol: "arrow.left.arrow.right", tint: ListeningTheme.rose)
                }
                .buttonStyle(ListeningPressStyle())
            }
        }
    }

    private func deviceHubTile(_ title: String, symbol: String, tint: Color, liveDot: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if liveDot {
                        LivePulseDot(color: tint)
                            .offset(x: 2, y: -2)
                    }
                }
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.text)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 2)
            Image(systemName: "chevron.forward")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(ListeningTheme.secondary)
                .accessibilityHidden(true)
        }
        .listeningTintedTile(tint, padding: 13, cornerRadius: 19)
        .contentShape(Rectangle())
    }

    private func deviceColumns(for deviceCount: Int) -> [GridItem] {
        if typeSize.isAccessibilitySize || deviceCount < 2 {
            return [GridItem(.flexible(), alignment: .top)]
        }
        return [GridItem(.adaptive(minimum: 256), spacing: 16, alignment: .top)]
    }

    private func deviceCard(_ d: DeviceStats, total: Double) -> some View {
        let share = total > 0 ? d.totalSeconds / total : 0
        let percentage = share.formatted(.percent.precision(.fractionLength(0)).locale(L10n.locale))
        let model = preferences.model(for: d)
        let appearance = preferences.appearance(d)
        let tint = appearance.color(for: "\(d.displayName) \(model ?? d.model)")
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                layout {
                    HeadphoneIcon(device: d, model: model, size: 28, appearance: appearance)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(preferences.name(for: d)).font(.headline)
                        if !d.subtitle.isEmpty {
                            Text(d.subtitle).font(.caption).foregroundStyle(ListeningTheme.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                    .accessibilityHidden(true)
            }
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.text("佩戴时长"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                    Text(Fmt.hm(d.totalSeconds))
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                Text(percentage)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(ListeningTheme.text)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(tint.opacity(0.15), in: Capsule())
                    .accessibilityLabel(L10n.format("佩戴时长占比 %@", percentage))
            }
            DeviceShareMeter(share: share, tint: tint)
                .frame(height: 7)
                .accessibilityHidden(true)
            cardMetrics(d)
        }
        .listeningTintedTile(tint, padding: 18, cornerRadius: 24)
        .contentShape(Rectangle())
    }

    private func cardMetrics(_ device: DeviceStats) -> some View {
        let values: [(label: String, value: String)] = [
            (L10n.text("佩戴次数"), device.sessionCount.formatted(.number.locale(L10n.locale))),
            (L10n.text("日均时长"), Fmt.hm(device.dailyAvgSeconds)),
            (L10n.text("平均音量"), String(format: "%.1f dB", device.avgDb)),
            (L10n.text("活跃天数"), device.activeDayCount.formatted(.number.locale(L10n.locale)))
        ]
        let columns = Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .leading),
                            count: typeSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(values, id: \.label) { item in
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.label).font(.caption).foregroundStyle(ListeningTheme.secondary)
                    Text(item.value).font(.subheadline.weight(.semibold).monospacedDigit())
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct LivePulseDot: View {
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        ZStack {
            if !reduceMotion {
                Circle()
                    .fill(color.opacity(0.45))
                    .frame(width: 10, height: 10)
                    .scaleEffect(pulsing ? 1.8 : 0.9)
                    .opacity(pulsing ? 0 : 0.7)
            }
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) {
                pulsing = true
            }
        }
    }
}

private struct DeviceShareMeter: View {
    let share: Double
    let tint: Color
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animatedShare = 0.0

    var body: some View {
        Canvas { context, size in
            let count = 20
            let gap = min(3, size.width / 40)
            let width = (size.width - gap * CGFloat(count - 1)) / CGFloat(count)
            let rtl = direction == .rightToLeft
            let current = reduceMotion ? share : animatedShare
            for tick in 0..<count {
                let index = rtl ? count - 1 - tick : tick
                let x = CGFloat(index) * (width + gap)
                let rect = CGRect(x: x, y: 0, width: width, height: size.height)
                context.fill(Path(roundedRect: rect, cornerRadius: min(width, size.height) / 2),
                             with: .color(tint.opacity(0.14)))
                let fraction = CGFloat(min(1, max(0, current * Double(count) - Double(tick))))
                if fraction > 0 {
                    let fillWidth = width * fraction
                    let fill = CGRect(x: rtl ? rect.maxX - fillWidth : x, y: 0, width: fillWidth, height: size.height)
                    context.fill(Path(roundedRect: fill, cornerRadius: min(fillWidth, size.height) / 2),
                                 with: .color(tint))
                }
            }
        }
        .onAppear {
            if reduceMotion {
                animatedShare = share
            } else {
                withAnimation(.spring(response: 0.65, dampingFraction: 0.85)) {
                    animatedShare = share
                }
            }
        }
        .onChange(of: share) { updated in
            withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85)) {
                animatedShare = updated
            }
        }
    }
}

private enum DeviceSort: String, CaseIterable, Identifiable {
    case duration, recent, name
    var id: Self { self }
    var title: String {
        switch self {
        case .duration: return L10n.text("佩戴时长")
        case .recent: return L10n.text("最近使用")
        case .name: return L10n.text("设备名称")
        }
    }
}

private struct DeviceOrganizationView: View {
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
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L10n.text("关闭")) { dismiss() } } }
            .confirmationDialog(L10n.text("恢复显示"), isPresented: Binding(
                get: { recovery != nil }, set: { if !$0 { recovery = nil } }
            ), presenting: recovery) { device in
                Button(L10n.text("恢复显示")) { preferences.setHidden(false, device: device) }
            }
        }
    }
}

// MARK: - Device detail

struct DeviceDetailView: View {
    let device: DeviceStats
    let total: Double
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences
    @State private var showingCatalog = false
    @State private var showingProduct = false
    @State private var editingName = false
    @State private var customName = ""
    @State private var sharing = false
    @State private var editingCollection = false
    @State private var collection = ""

    var body: some View {
        ListeningPage(maximumWidth: 1120) {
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
    }

    private var deviceControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { showingProduct = true } label: {
                HStack {
                    HeadphoneIcon(device: device, model: preferences.model(for: device), size: 36, appearance: preferences.appearance(device))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(preferences.name(for: device)).font(.headline)
                        if !device.subtitle.isEmpty { Text(device.subtitle).font(.caption).foregroundStyle(ListeningTheme.secondary) }
                    }
                    Spacer()
                    Image(systemName: "info.circle").foregroundStyle(ListeningTheme.accent)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(L10n.text("产品资料"))
            Button {
                customName = preferences.name(for: device)
                editingName = true
            } label: { Label(L10n.text("修改设备名称"), systemImage: "pencil") }
            Button { showingCatalog = true } label: {
                HStack {
                    Label(L10n.text("选择耳机型号"), systemImage: "slider.horizontal.3")
                    if preferences.modelOverride(for: device) == HeadphoneCatalog.unknownModel {
                        Spacer(minLength: 8)
                        Text(L10n.text("未知型号")).foregroundStyle(ListeningTheme.secondary)
                    }
                }
            }
            Button {
                collection = preferences.collection(device)
                editingCollection = true
            } label: {
                Label(L10n.text("设备分组"), systemImage: "folder")
            }
            Picker(L10n.text("设备配色"), selection: Binding(
                get: { preferences.appearance(device) },
                set: { preferences.setAppearance($0, device: device) }
            )) {
                ForEach(DeviceColor.allCases) { Text($0.title).tag($0) }
            }
            Button {
                showReport(device)
            } label: {
                Label(L10n.text("查看设备报告"), systemImage: "chart.line.uptrend.xyaxis")
            }
            .listeningActionStyle(prominent: true)
            .tint(ListeningTheme.mint)
            Button { sharing = true } label: { Label(L10n.text("分享耳机档案"), systemImage: "square.and.arrow.up") }
                .listeningActionStyle()
                .tint(ListeningTheme.rose)
        }
        .listeningPanel()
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
}
