import Charts
import SwiftUI
import UniformTypeIdentifiers

struct PlatformReportView: View {
    let device: DeviceStats
    let anchor: Date
    let coverageStart: Date?
    let modelOverride: String?
    let product: HeadphoneCatalog.Product?
    let allDevices: [DeviceStats]
    @State private var period = Period.month
    @State private var exporting = false
    @State private var exportDocument: ListeningCSV?
    @State private var exportError: String?
    @State private var customStart: Date
    @State private var customEnd: Date
    @State private var filteredReport: FilteredReport?
    @AppStorage("preferences.theme") private var selectedThemeRaw = ThemeChoice.system.rawValue
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true
    @AppStorage(WinterPreferences.snowfallKey) private var winterSnowfall = WinterPreferences.defaultEnabled
    @AppStorage(DisplayInsetsPreferences.autoKey) private var autoInsets = true
    @AppStorage(DisplayInsetsPreferences.topKey) private var manualInsetTop = 0.0
    @AppStorage(DisplayInsetsPreferences.bottomKey) private var manualInsetBottom = 0.0
    @AppStorage(DisplayInsetsPreferences.sideKey) private var manualInsetSide = 0.0
    @AppStorage(DisplayInsetsPreferences.cornerKey) private var manualInsetCorner = 0.0
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(device: DeviceStats, anchor: Date, coverageStart: Date? = nil, modelOverride: String?, product: HeadphoneCatalog.Product?, allDevices: [DeviceStats] = []) {
        self.device = device
        self.anchor = anchor
        self.coverageStart = coverageStart
        self.modelOverride = modelOverride
        self.product = product
        self.allDevices = allDevices
        let calendar = StatsEngine().calendar
        let end = calendar.startOfDay(for: anchor)
        _customEnd = State(initialValue: end)
        _customStart = State(initialValue: calendar.date(byAdding: .day, value: -29, to: end) ?? end)
    }

    private enum Period: Int, CaseIterable, Identifiable {
        case week = 7, month = 30, quarter = 90, year = 365, all = 0, custom = -1
        var id: Int { rawValue }

        var title: String {
            switch self {
            case .week: L10n.text("近 7 天")
            case .month: L10n.text("近 30 天")
            case .quarter: L10n.text("近 90 天")
            case .year: L10n.text("近一年")
            case .all: L10n.text("全部")
            case .custom: L10n.text("自定义")
            }
        }
    }

    private struct TrendPoint: Identifiable {
        let date: Date
        let seconds: Double
        var id: Date { date }
    }

    private struct ReportRequest: Hashable {
        let deviceID: String
        let period: Period
        let range: Range<Date>?
        let coverageStart: Date?
    }

    private struct FilteredReport {
        let request: ReportRequest
        let device: DeviceStats
        let effectiveRange: Range<Date>?
        let clippedByCoverage: Bool
        let days: Int?
        let previousSeconds: Double?
        let activeDeviceCount: Int
        let topDeviceShare: Double?
        let trend: [TrendPoint]
        let milestones: ListeningMilestones
    }

    var body: some View {
        let request = ReportRequest(deviceID: device.id, period: period, range: selectedRange, coverageStart: coverageStart)
        let filtered = filteredReport.flatMap { $0.request == request ? $0 : nil }
        let report = filtered?.device
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(device.id.isEmpty ? L10n.text("全部耳机") : device.displayName)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        if let first = report?.first, let last = report?.last {
                            Text("\(displayDate(first)) – \(displayDate(last))")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    let _ = autoHolidayTheme
                    let effectiveHeaderTheme = (ThemeChoice(rawValue: selectedThemeRaw) ?? .system).resolvedEffective
                    if effectiveHeaderTheme.isFestival {
                        FestivalOrnamentView(theme: effectiveHeaderTheme, height: 68)
                    }
                }

                if let product {
                    DisclosureGroup {
                        VStack(alignment: .leading, spacing: 8) {
                            HeadphoneProductSpecifications(product: product)
                        }
                        .padding(.vertical, 8)
                    } label: {
                        Label(product.name, systemImage: product.symbol)
                    }
                } else if let modelOverride {
                    Label(modelOverride == HeadphoneCatalog.unknownModel ? L10n.text("未知型号") : modelOverride,
                          systemImage: "headphones")
                        .foregroundStyle(.secondary)
                }

                ViewThatFits(in: .horizontal) {
                    periodPicker.pickerStyle(.segmented).fixedSize(horizontal: true, vertical: false)
                    periodPicker.pickerStyle(.menu)
                }

                if period == .custom {
                    ViewThatFits(in: .horizontal) {
                        HStack { customDates }.fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading) { customDates }
                    }
                }

                if let report, let filtered {
                    if filtered.clippedByCoverage, let coverageStart {
                        Label(
                            L10n.format("当前健康历史授权自 %@ 起，日均仅统计已授权天数。", displayDate(coverageStart)),
                            systemImage: "info.circle"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    if report.totalSeconds > 0 {
                        summary(report, selectedDays: filtered.days)
                        ListeningAnalysisButton(report: report, history: device, range: filtered.effectiveRange,
                                                previousSeconds: filtered.previousSeconds)
                            .buttonStyle(.borderedProminent)
                            .tint(.teal)
                            .id(request)
                        trend(filtered.trend)
                            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme, frosted: true, snowVariant: .leftDrift))
                        ListeningRhythmHeatmap(library: report.library)
                            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme))
                        ListeningTimeMachineCard(
                            stats: report,
                            anchor: anchor,
                            deviceCount: filtered.activeDeviceCount,
                            topDeviceShare: filtered.topDeviceShare,
                            periodDays: filtered.days
                        )
                            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme, frosted: true, snowVariant: .rightDrift))
                        ListeningAchievementWallView(
                            stats: report,
                            deviceCount: filtered.activeDeviceCount,
                            topDeviceShare: filtered.topDeviceShare,
                            periodDays: filtered.days
                        )
                            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme))
                        milestones(filtered.milestones)
                            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme, frosted: true, snowVariant: .splitPatches))
                        breakdown(L10n.text("来源设备"), values: report.library.sourceTotals)
                    } else {
                        ContentUnavailableView(L10n.text("暂无统计"), systemImage: "chart.bar.xaxis")
                    }
                } else {
                    ProgressView()
                }
            }
            .padding(DisplayInsetsPreferences.resolveContentPadding(
                baseHorizontal: 24,
                baseTop: 24,
                baseBottom: 24,
                systemInsets: EdgeInsets(),
                auto: autoInsets,
                top: manualInsetTop,
                bottom: manualInsetBottom,
                side: manualInsetSide,
                corner: manualInsetCorner
            ))
            .frame(maxWidth: 980, alignment: .leading)
            .frame(maxWidth: .infinity)
            .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.84), value: period)
        }
        .background {
            let _ = autoHolidayTheme
            let activeTheme = (ThemeChoice(rawValue: selectedThemeRaw) ?? .system).resolvedEffective
            let palette = activeTheme.palette
            let accent = Color.adaptive(light: palette.lightAccent, dark: palette.darkAccent)
            let bg = Color.adaptive(light: palette.lightBg, dark: palette.darkBg)
            let isFest = activeTheme.isFestival
            let secondaryGlow = isFest ? activeTheme.festivalSecondaryGlow : Color.blue
            ZStack {
                bg
                RadialGradient(colors: [accent.opacity(colorScheme == .dark ? (isFest ? 0.24 : 0.18) : 0.14), .clear],
                               center: .topTrailing, startRadius: 10, endRadius: 520)
                RadialGradient(colors: [secondaryGlow.opacity(colorScheme == .dark ? (isFest ? 0.22 : 0.12) : 0.10), .clear],
                               center: .bottomLeading, startRadius: 10, endRadius: 480)
                if isFest {
                    let midGlow = activeTheme.previewColors.1
                    RadialGradient(colors: [midGlow.opacity(0.16), .clear],
                                   center: UnitPoint(x: 0.45, y: 0.18), startRadius: 10, endRadius: 400)
                }
                if winterSnowfall {
                    WinterSnowfallCanvas(horizonBottomOffset: 54)
                }
            }
            .ignoresSafeArea()
        }
        .tint({
            let _ = autoHolidayTheme
            let palette = (ThemeChoice(rawValue: selectedThemeRaw) ?? .system).resolvedEffective.palette
            return Color.adaptive(light: palette.lightAccent, dark: palette.darkAccent)
        }())
        .toolbar {
            Button {
                guard let report, report.totalSeconds > 0 else { return }
                exportDocument = ListeningCSV(report: report)
                exporting = true
            } label: {
                Label(L10n.text("导出每日汇总 CSV"), systemImage: "square.and.arrow.up")
            }
            .disabled((report?.totalSeconds ?? 0) == 0)
        }
        .task(id: request) {
            guard filteredReport?.request != request else { return }
            let result = await Task.detached(priority: .userInitiated) { [device, allDevices] in
                Self.makeReport(for: device, allDevices: allDevices, request: request)
            }.value
            guard !Task.isCancelled else { return }
            filteredReport = result
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .commaSeparatedText, defaultFilename: "PodsStats") { result in
            if case .failure(let error) = result { exportError = error.localizedDescription }
        }
        .alert(L10n.text("导出每日汇总 CSV"), isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button(L10n.text("关闭")) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
    }

    private var periodPicker: some View {
        Picker(L10n.text("日期范围"), selection: $period) {
            ForEach(Period.allCases) { Text($0.title).tag($0) }
        }
    }

    @ViewBuilder
    private var customDates: some View {
        DatePicker(L10n.text("起始日期"), selection: $customStart, in: ...customEnd, displayedComponents: .date)
        DatePicker(L10n.text("结束日期"), selection: $customEnd, in: customStart..., displayedComponents: .date)
    }

    private var selectedRange: Range<Date>? {
        guard period != .all else { return nil }
        let calendar = StatsEngine().calendar
        let lastDay = calendar.startOfDay(for: period == .custom ? customEnd : anchor)
        guard let end = calendar.date(byAdding: .day, value: 1, to: lastDay),
              let start = period == .custom
                ? calendar.startOfDay(for: customStart)
                : calendar.date(byAdding: .day, value: 1 - period.rawValue, to: lastDay) else {
            return nil
        }
        return start..<end
    }

    private func summary(_ report: DeviceStats, selectedDays: Int?) -> some View {
        let dailyAverage = selectedDays.map { report.totalSeconds / Double($0) } ?? report.dailyAvgSeconds
        let metrics: [(title: String, value: String, icon: String, color: Color)] = [
            (L10n.text("聆听时长"), duration(report.totalSeconds), "clock", .teal),
            (L10n.text("活跃天数"), report.activeDayCount.formatted(), "calendar", .blue),
            (L10n.text("日均时长"), duration(dailyAverage), "chart.bar", .blue),
            (L10n.text("平均音量"), report.measuredSeconds > 0 ? String(format: "%.1f dB", report.avgDb) : "—",
             "speaker.wave.2", .orange)
        ]
        let columns = typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 140), spacing: 10, alignment: .topLeading)]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(metrics.indices, id: \.self) { index in
                let metric = metrics[index]
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text(metric.title).foregroundStyle(.secondary)
                    } icon: {
                        Image(systemName: metric.icon).foregroundStyle(metric.color)
                    }
                    .font(.subheadline)
                    Text(metric.value)
                        .font(.title2.weight(.semibold).monospacedDigit())
                        .contentTransition(reduceMotion ? .identity : .numericText())
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: metric.value)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background {
                    let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
                    Group {
                        if reduceTransparency {
                            shape.fill(metric.color.opacity(0.12))
                        } else {
                            let trans = max(0, min(1, cardTransparency))
                            let materialAlpha = trans > 0.35 ? max(0.38, 1.0 - (trans - 0.35) * 0.9) : 1.0
                            let solidMix = trans < 0.35 ? ((0.35 - trans) / 0.35) * 0.65 : 0.0
                            shape.fill(.ultraThinMaterial)
                                .opacity(materialAlpha)
                                .overlay {
                                    if solidMix > 0 {
                                        shape.fill((colorScheme == .dark ? Color(white: 0.11) : Color.white).opacity(solidMix))
                                    }
                                    shape.fill(
                                        LinearGradient(colors: [metric.color.opacity(0.16), .clear],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                                    )
                                }
                        }
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            LinearGradient(colors: [Color.white.opacity(colorScheme == .dark ? 0.24 : 0.78),
                                                    metric.color.opacity(0.26)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1
                        )
                        .allowsHitTesting(false)
                }
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.05), radius: 12, y: 4)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func trend(_ points: [TrendPoint]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(L10n.text("聆听趋势"), symbol: "chart.xyaxis.line", color: .blue)
            Chart(points) { point in
                BarMark(
                    x: .value(L10n.text("日期范围"), point.date),
                    y: .value(L10n.text("聆听时长"), point.seconds / 3600)
                )
                .foregroundStyle(Color.blue.gradient)
                .accessibilityLabel(displayDate(point.date))
                .accessibilityValue(duration(point.seconds))
            }
            .chartYAxisLabel("h")
            .frame(height: 170)
        }
    }

    // 周期统计、趋势日期解析与里程碑在同一个后台任务中完成，外观刷新直接复用。
    nonisolated private static func makeReport(for device: DeviceStats, allDevices: [DeviceStats], request: ReportRequest) -> FilteredReport {
        let engine = StatsEngine()
        let report: DeviceStats
        let effectiveRange: Range<Date>?
        let clippedByCoverage: Bool
        let days: Int?
        let previousSeconds: Double?
        if let range = request.range {
            let coverageDay = request.coverageStart.map { engine.calendar.startOfDay(for: $0) }
            let clipped = coverageDay.map { $0 > range.lowerBound } ?? false
            let lower = clipped ? min(range.upperBound, coverageDay!) : range.lowerBound
            let activeRange = lower..<range.upperBound
            let count = max(1, engine.calendar.dateComponents([.day], from: activeRange.lowerBound, to: activeRange.upperBound).day ?? 1)
            let prevStart = engine.calendar.date(byAdding: .day, value: -count, to: activeRange.lowerBound)
            report = engine.report(for: device, in: activeRange)
            effectiveRange = activeRange
            clippedByCoverage = clipped
            days = count
            // 若上一对比周期落在有限健康授权范围之前，则省略同比避免误报偏低结果。
            if let prevStart, coverageDay.map({ prevStart >= $0 }) ?? true {
                previousSeconds = engine.seconds(for: device, in: prevStart..<activeRange.lowerBound)
            } else {
                previousSeconds = nil
            }
        } else {
            report = device
            effectiveRange = nil
            clippedByCoverage = false
            days = nil
            previousSeconds = nil
        }

        let activeDeviceCount: Int
        let topDeviceShare: Double?
        if !device.id.isEmpty {
            activeDeviceCount = report.totalSeconds > 0 ? 1 : 0
            topDeviceShare = report.totalSeconds > 0 ? 1.0 : nil
        } else {
            let scopedTotals: [Double] = allDevices.map { item in
                if let range = effectiveRange {
                    return engine.seconds(for: item, in: range)
                }
                return item.totalSeconds
            }
            let overOneMinute = scopedTotals.filter { $0 > 60 }.count
            activeDeviceCount = overOneMinute > 0 ? overOneMinute : scopedTotals.filter { $0 > 0 }.count
            if let maxSeconds = scopedTotals.max(), maxSeconds > 0, report.totalSeconds > 0 {
                topDeviceShare = min(1.0, maxSeconds / report.totalSeconds)
            } else {
                topDeviceShare = nil
            }
        }

        return FilteredReport(request: request, device: report, effectiveRange: effectiveRange,
                              clippedByCoverage: clippedByCoverage, days: days, previousSeconds: previousSeconds,
                              activeDeviceCount: activeDeviceCount, topDeviceShare: topDeviceShare,
                              trend: trendPoints(report, period: request.period),
                              milestones: ListeningMilestones(dailyTotals: report.library.dailyTotals))
    }

    nonisolated private static func trendPoints(_ report: DeviceStats, period: Period) -> [TrendPoint] {
        let date = DateFormatter()
        date.calendar = Calendar(identifier: .gregorian)
        date.locale = Locale(identifier: "en_US_POSIX")
        let byMonth = period == .all || period == .year || report.library.dailyTotals.count > 120
        date.dateFormat = byMonth ? "yyyy-MM" : "yyyy-MM-dd"
        let values: [(String, Double)] = byMonth
            ? report.monthly
            : report.library.dailyTotals.sorted { $0.key < $1.key }
        return values.compactMap { key, seconds in
            date.date(from: key).map { TrendPoint(date: $0, seconds: seconds) }
        }
    }

    private func milestones(_ milestones: ListeningMilestones) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            heading(L10n.text("聆听里程碑"), symbol: "trophy", color: .pink)
            ForEach(milestones.upcoming) { next in
                ProgressView(value: next.fraction) {
                    Text(L10n.format("下一节点 · %@", milestoneTitle(next.kind)))
                }
                .tint(.pink)
            }
            DisclosureGroup(L10n.format("已达成 %lld 项", Int64(milestones.achievements.count))) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(milestones.achievements) { item in
                        LabeledContent(milestoneTitle(item.kind), value: item.day)
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }

    private func milestoneTitle(_ kind: ListeningMilestones.Kind) -> String {
        switch kind {
        case .firstDay: L10n.text("首次聆听")
        case .listeningHours(let hours): L10n.format("累计聆听 %lld 小时", Int64(hours))
        case .activeDays(let days): L10n.format("活跃 %lld 天", Int64(days))
        }
    }

    @ViewBuilder
    private func breakdown(_ title: String, values: [String: Double]) -> some View {
        if !values.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                heading(title, symbol: "square.stack", color: .teal)
                let ordered = values.sorted { $0.value > $1.value }
                ForEach(ordered, id: \.key) { name, seconds in
                    LabeledContent(name, value: duration(seconds))
                }
            }
            .modifier(PlatformGlassCard(reduceTransparency: reduceTransparency, colorScheme: colorScheme))
        }
    }

    private func heading(_ title: String, symbol: String, color: Color) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
    }

    private func displayDate(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.abbreviated).day().locale(L10n.locale))
    }

    private func duration(_ seconds: Double) -> String {
        let seconds = Int(seconds.rounded())
        if seconds >= 3600 { return "\(seconds / 3600) h \(seconds / 60 % 60) min" }
        if seconds >= 60 { return "\(seconds / 60) min" }
        return "\(seconds) s"
    }
}

private struct PlatformGlassCard: ViewModifier {
    let reduceTransparency: Bool
    let colorScheme: ColorScheme
    var frosted = false
    var snowVariant: WinterSnowCapVariant = .plushMound
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let trans = max(0, min(1, cardTransparency))
        let materialAlpha = trans > 0.35 ? max(0.38, 1.0 - (trans - 0.35) * 0.9) : 1.0
        let solidMix = trans < 0.35 ? ((0.35 - trans) / 0.35) * 0.65 : 0.0
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background {
                if reduceTransparency {
                    shape.fill(Color.secondary.opacity(0.08))
                } else {
                    shape.fill(.ultraThinMaterial)
                        .opacity(materialAlpha)
                        .overlay {
                            if solidMix > 0 {
                                shape.fill((colorScheme == .dark ? Color(white: 0.11) : Color.white).opacity(solidMix))
                            }
                        }
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(colorScheme == .dark ? 0.22 : 0.78),
                                            Color.secondary.opacity(0.22)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
            }
            .winterCardDecoration(cornerRadius: 22, variant: snowVariant, enabled: frosted)
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.16 : 0.05), radius: 14, y: 5)
    }
}

private struct ListeningCSV: FileDocument {
    static let readableContentTypes: [UTType] = [.commaSeparatedText]
    private let data: Data

    init(report: DeviceStats) {
        let rows = report.library.dailyTotals.sorted { $0.key < $1.key }.map { day, seconds in
            "\(day),\(Int(seconds.rounded()))"
        }
        data = Data((["date,listening_seconds"] + rows).joined(separator: "\r\n").utf8)
    }

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = contents
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
