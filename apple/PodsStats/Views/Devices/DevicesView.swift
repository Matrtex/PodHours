// 「设备」标签页：主力耳机列表、实时电量、设备目录与音频工具入口。

import SwiftUI

struct DevicesView: View {
    let combined: DeviceStats?
    let devices: [DeviceStats]
    let rawDevices: [DeviceStats]
    let anchor: Date
    let revision: UUID?
    let onRefresh: () async -> Void
    let showReport: (DeviceStats) -> Void
    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var portfolio = DevicePortfolioStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @AppStorage("preferences.deviceSort") private var sort = DeviceSort.duration
    @State private var sheet: DeviceSheet?
    @State private var viewMode: DevicesViewMode = .list
    @State private var showRetiredSection = false
    @State private var scopeSnapshot: ScopeSnapshot?

    private let engine = StatsEngine()

    private struct ScopeRequest: Equatable {
        let revision: UUID?
        let rangeDays: Int?
        let anchor: Date
        let sort: DeviceSort
        let nameRevision: Int
        let retiredIDs: Set<String>
    }

    private struct ScopeSnapshot {
        let request: ScopeRequest
        let combined: DeviceStats?
        let orderedDevices: [DeviceStats]
        let activeList: [DeviceStats]
        let retiredList: [DeviceStats]
        let deviceSeconds: Double
    }

    private enum DevicesViewMode: String, CaseIterable, Identifiable {
        case list, overview
        var id: Self { self }
        var title: String { L10n.text(self == .list ? "设备列表" : "耳机概览") }
    }

    private enum DeviceSheet: String, Identifiable {
        case organize, catalog, output, tools, addCustom
        var id: Self { self }
    }

    private var currentRequest: ScopeRequest {
        ScopeRequest(
            revision: revision,
            rangeDays: portfolio.defaultDeviceRange.days,
            anchor: anchor,
            sort: sort,
            nameRevision: sort == .name ? preferences.names.count ^ preferences.models.count : 0,
            retiredIDs: portfolio.retiredIDs
        )
    }

    private func sortDevices(_ list: [DeviceStats], by sort: DeviceSort) -> [DeviceStats] {
        switch sort {
        case .duration: return list.sorted { $0.totalSeconds > $1.totalSeconds }
        case .recent: return list.sorted { ($0.last ?? .distantPast) > ($1.last ?? .distantPast) }
        case .name: return list.sorted { preferences.name(for: $0).localizedStandardCompare(preferences.name(for: $1)) == .orderedAscending }
        }
    }

    private func fallbackSnapshot(for request: ScopeRequest) -> ScopeSnapshot {
        let ordered = sortDevices(devices, by: request.sort)
        let active = ordered.filter { !portfolio.isRetired($0.id) }
        let retired = ordered.filter { portfolio.isRetired($0.id) }
        let total = ordered.reduce(0) { $0 + $1.totalSeconds }
        return ScopeSnapshot(
            request: request,
            combined: combined,
            orderedDevices: ordered,
            activeList: active,
            retiredList: retired,
            deviceSeconds: total
        )
    }

    var body: some View {
        NavigationStack {
            ListeningPage(onRefresh: onRefresh, wallpaper: .devices) {
                ListeningHeading(title: L10n.text("设备")) {
                    HStack(spacing: 8) {
                        Button { sheet = .addCustom } label: {
                            Image(systemName: "plus")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("添加耳机"))

                        Menu {
                            Picker(L10n.text("默认统计范围"), selection: $portfolio.defaultDeviceRange) {
                                ForEach(DeviceRangeChoice.allCases) { Text($0.title).tag($0) }
                            }
                            Picker(L10n.text("排序"), selection: $sort) {
                                ForEach(DeviceSort.allCases) { Text($0.title).tag($0) }
                            }
                            Button { sheet = .organize } label: { Label(L10n.text("整理设备"), systemImage: "square.stack") }
                        } label: {
                            Image(systemName: "line.3.horizontal.decrease")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 36))
                        .accessibilityLabel(L10n.text("整理设备"))
                        .disabled(rawDevices.isEmpty)
                    }
                }
                let request = currentRequest
                let activeSnapshot = scopeSnapshot ?? fallbackSnapshot(for: request)
                if let activeCombined = activeSnapshot.combined {
                    let deviceSeconds = activeSnapshot.deviceSeconds
                    let currentOrdered = activeSnapshot.orderedDevices
                    HStack(spacing: 10) {
                        Picker(L10n.text("视图模式"), selection: $viewMode) {
                            ForEach(DevicesViewMode.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Menu {
                            ForEach(DeviceRangeChoice.allCases) { choice in
                                Button {
                                    portfolio.defaultDeviceRange = choice
                                } label: {
                                    if portfolio.defaultDeviceRange == choice {
                                        Label(choice.title, systemImage: "checkmark")
                                    } else {
                                        Text(choice.title)
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(portfolio.defaultDeviceRange.title)
                                Image(systemName: "chevron.down").font(.caption2)
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ListeningTheme.mint)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .listeningGlassControl(tint: ListeningTheme.mint, selected: true, interactive: true)
                        }
                    }
                    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.84), value: viewMode)

                    if viewMode == .overview {
                        DeviceOverviewView(
                            combined: activeCombined,
                            devices: currentOrdered,
                            anchor: anchor,
                            rangeTitle: portfolio.defaultDeviceRange.title,
                            showReport: showReport
                        )
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                    } else {
                        devicesHeroStage(combined: activeCombined, devicesList: currentOrdered, deviceSeconds: deviceSeconds)
                        deviceActionHub(orderedDevices: currentOrdered)
                        let activeList = activeSnapshot.activeList
                        let retiredList = activeSnapshot.retiredList
                        let sections = Dictionary(grouping: activeList) { preferences.collection($0) }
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
                        if !retiredList.isEmpty {
                            DisclosureGroup(
                                L10n.format("已退役设备（%lld）", Int64(retiredList.count)),
                                isExpanded: $showRetiredSection
                            ) {
                                LazyVGrid(columns: deviceColumns(for: retiredList.count), alignment: .leading, spacing: 14) {
                                    ForEach(retiredList) { device in
                                        NavigationLink {
                                            DeviceDetailView(device: device, total: deviceSeconds, showReport: showReport)
                                        } label: {
                                            deviceCard(device, total: deviceSeconds).opacity(0.78)
                                        }
                                        .buttonStyle(ListeningPressStyle())
                                    }
                                }
                                .padding(.top, 10)
                            }
                            .listeningPanel()
                        }
                    }
                } else {
                    deviceActionHub(orderedDevices: [])
                    ListeningEmptyState(title: L10n.text("暂无设备"))
                }
                customDisplayDevicesSection
            }
            .toolbar(.hidden, for: .navigationBar)
            .listeningBarBackground(for: .tabBar)
            .task(id: currentRequest) {
                let request = currentRequest
                let rawList = devices
                let rawCombined = combined
                let retiredIDs = portfolio.retiredIDs
                let engine = self.engine
                let computed = await Task.detached(priority: .userInitiated) { () -> ([DeviceStats], DeviceStats?) in
                    guard let days = request.rangeDays else {
                        return (rawList, rawCombined)
                    }
                    let cal = engine.calendar
                    let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: request.anchor)) ?? request.anchor
                    let start = cal.date(byAdding: .day, value: -days, to: end) ?? request.anchor
                    let scopedList = rawList.map { engine.report(for: $0, in: start..<end) }
                    let scopedCombined = rawCombined.map { engine.report(for: $0, in: start..<end) }
                    return (scopedList, scopedCombined)
                }.value
                guard !Task.isCancelled else { return }
                let ordered = sortDevices(computed.0, by: request.sort)
                let active = ordered.filter { !retiredIDs.contains($0.id) }
                let retired = ordered.filter { retiredIDs.contains($0.id) }
                let total = ordered.reduce(0) { $0 + $1.totalSeconds }
                scopeSnapshot = ScopeSnapshot(
                    request: request,
                    combined: computed.1,
                    orderedDevices: ordered,
                    activeList: active,
                    retiredList: retired,
                    deviceSeconds: total
                )
            }
            .sheet(item: $sheet) { destination in
                switch destination {
                case .organize: DeviceOrganizationView(devices: rawDevices)
                case .catalog: HeadphoneDirectoryView()
                case .output: AudioOutputView()
                case .addCustom: AddCustomDisplayDeviceSheet()
                case .tools:
                    NavigationStack {
                        HeadphoneChecksView()
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button { sheet = nil } label: { Image(systemName: "xmark") }
                                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                                        .accessibilityLabel(L10n.text("关闭"))
                                }
                            }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func devicesHeroStage(combined: DeviceStats, devicesList: [DeviceStats], deviceSeconds: Double) -> some View {
        let showRing = !preferences.minimalEffects && preferences.homeMotion != .minimal
        let isPad = horizontalSize == .regular
        VStack(spacing: 16) {
            ZStack {
                StarHaloRing(
                    tint: ListeningTheme.mint,
                    highlight: ListeningTheme.blue,
                    animated: showRing,
                    size: isPad ? 216 : 184
                )
                VStack(spacing: 6) {
                    Image(systemName: "music.note")
                        .font(.system(size: isPad ? 38 : 32, weight: .semibold))
                        .foregroundStyle(ListeningTheme.mint)
                    MatrixDurationDisplay(
                        seconds: combined.totalSeconds,
                        tint: ListeningTheme.text,
                        accent: ListeningTheme.mint,
                        dotSize: 3.8,
                        usesMatrix: preferences.usesMatrixClock
                    )
                    Text(L10n.format("%lld 副已读取设备", Int64(devices.count)))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .frame(maxWidth: .infinity)

            if !devicesList.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(devicesList.prefix(6)) { device in
                            let share = deviceSeconds > 0 ? device.totalSeconds / deviceSeconds : 0
                            let model = preferences.model(for: device)
                            let appearance = preferences.appearance(device)
                            let tint = appearance.color(for: "\(device.displayName) \(model ?? device.model)")
                            NavigationLink {
                                DeviceDetailView(device: device, total: deviceSeconds, showReport: showReport)
                            } label: {
                                VStack(spacing: 10) {
                                    HStack {
                                        Text("AUTO-DETECTED")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(tint)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(tint.opacity(0.16), in: Capsule())
                                        Spacer()
                                        Text(share, format: .percent.precision(.fractionLength(0)))
                                            .font(.caption.weight(.bold).monospacedDigit())
                                            .foregroundStyle(ListeningTheme.secondary)
                                    }
                                    HeadphoneIcon(device: device, model: model, size: isPad ? 60 : 52, appearance: appearance)
                                    Text(preferences.name(for: device))
                                        .font(.headline)
                                        .lineLimit(1)
                                    Text(Fmt.hm(device.totalSeconds))
                                        .font(.title3.weight(.bold).monospacedDigit())
                                        .foregroundStyle(tint)
                                }
                                .padding(15)
                                .frame(width: isPad ? 280 : 244)
                                .background(
                                    LinearGradient(
                                        colors: [tint.opacity(0.14), ListeningTheme.surface.opacity(0.45)],
                                        startPoint: .topTrailing,
                                        endPoint: .bottomLeading
                                    ),
                                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .strokeBorder(tint.opacity(0.28), lineWidth: 1)
                                        .allowsHitTesting(false)
                                }
                            }
                            .buttonStyle(ListeningPressStyle())
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            LiveAudioBatteryPill()
        }
        .listeningSummaryPanel(ListeningTheme.mint, highlight: ListeningTheme.blue, snowVariant: .rightDrift)
    }

    @ViewBuilder
    private var customDisplayDevicesSection: some View {
        if !preferences.customDevices.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(L10n.text("外观展示设备"), systemImage: "sparkles.rectangle.stack")
                        .listeningSectionHeading()
                        .foregroundStyle(ListeningTheme.blue)
                    Spacer()
                    Button { sheet = .addCustom } label: {
                        Label(L10n.text("添加"), systemImage: "plus")
                            .font(.caption.weight(.semibold))
                    }
                    .listeningActionStyle()
                }
                ForEach(preferences.customDevices) { custom in
                    let appearance = DeviceColor(rawValue: custom.color) ?? .automatic
                    let tint = appearance.color(for: "\(custom.name) \(custom.model)")
                    let pseudo = DeviceStats(
                        id: custom.id,
                        displayName: custom.name,
                        subtitle: L10n.text("外观展示（不计入健康统计）"),
                        model: custom.model
                    )
                    HStack(spacing: 12) {
                        HeadphoneIcon(device: pseudo, model: custom.model.isEmpty ? nil : custom.model,
                                      size: 28, appearance: appearance)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(custom.name).font(.headline)
                            Text(custom.model.isEmpty ? L10n.text("自定义外观设备") : custom.model)
                                .font(.caption)
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            preferences.removeCustomDisplayDevice(id: custom.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("移除"))
                    }
                    .listeningTintedTile(tint, padding: 14, cornerRadius: 18)
                }
            }
        }
    }

    private func deviceActionHub(orderedDevices: [DeviceStats]) -> some View {
        ListeningActionGrid {
            Button { sheet = .output } label: {
                ListeningActionLabel(title: L10n.text("当前音频输出"), symbol: "speaker.wave.2", tint: ListeningTheme.mint)
            }
            Button { sheet = .tools } label: {
                ListeningActionLabel(title: L10n.text("耳机工具"), symbol: "slider.horizontal.3", tint: ListeningTheme.amber)
            }
            Button { sheet = .catalog } label: {
                ListeningActionLabel(title: L10n.text("音频设备目录"), symbol: "books.vertical", tint: ListeningTheme.blue)
            }
            if devices.count >= 2 {
                NavigationLink {
                    DeviceComparisonView(devices: orderedDevices, anchor: anchor, revision: revision)
                } label: {
                    ListeningActionLabel(title: L10n.text("对比耳机"), symbol: "arrow.left.arrow.right", tint: ListeningTheme.rose)
                }
            }
        }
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
                    HeadphoneIcon(
                        device: d,
                        model: model,
                        size: horizontalSize == .regular ? 34 : 28,
                        appearance: appearance
                    )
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
