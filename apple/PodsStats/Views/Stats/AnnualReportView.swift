// 年度聆听多页故事回顾视图：支持分页浏览、单页保存分享、极光流彩背景与 1080×1920 竖屏视频导出。

import Photos
import SwiftUI

struct AnnualReportView: View {
    let combined: DeviceStats
    let devices: [DeviceStats]
    let revision: UUID?

    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var exporter = AnnualVideoExportManager.shared
    @State private var summary: AnnualSummary?
    @State private var year: Int
    @State private var pageIndex = 0
    @State private var sharing = false
    @State private var rank: Int?
    @State private var singlePageNotice: String?
    @State private var quickSharePayload: QuickSharePayload?

    private struct QuickSharePayload: Identifiable {
        let id = UUID()
        let data: Data
        let image: UIImage
        let caption: String
    }

    private let engine = StatsEngine()

    private struct Request: Equatable {
        let year: Int
        let revision: UUID?
    }

    private struct AnnualSummary {
        let request: Request
        let report: DeviceStats
        let top: [(DeviceStats, Double)]
    }

    init(combined: DeviceStats, devices: [DeviceStats], revision: UUID?) {
        self.revision = revision
        self.combined = combined
        self.devices = devices
        let defaultYear = Int(combined.monthly.last?.month.prefix(4) ?? "")
            ?? StatsEngine().calendar.component(.year, from: Date())
        _year = State(initialValue: defaultYear)
    }

    private var years: [Int] {
        let available = combined.monthly.compactMap { Int($0.month.prefix(4)) }
        return Set(available).sorted(by: >)
    }

    var body: some View {
        let request = Request(year: year, revision: revision)
        let current = summary?.request == request ? summary : nil

        ZStack {
            auroraStoryBackground(paused: exporter.isExporting)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                if !years.isEmpty {
                    HStack(spacing: 10) {
                        ListeningGlassMenuPicker(
                            title: L10n.text("回顾年份"),
                            selection: $year,
                            options: years
                        ) { String($0) }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .listeningPanel(padding: 0, cornerRadius: 18)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                }

                if let current {
                    TabView(selection: $pageIndex) {
                        overviewStoryPage(current.report).tag(0)
                        peakMonthStoryPage(current.report).tag(1)
                        sessionRhythmStoryPage(current.report).tag(2)
                        devicesStoryPage(current.report, top: current.top).tag(3)
                        closingStoryPage(current.report, top: current.top).tag(4)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .always))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    bottomStoryToolbar(current: current)
                } else {
                    Spacer()
                    ProgressView(L10n.text("正在生成年度回顾…"))
                        .tint(.white)
                        .foregroundStyle(.white)
                    Spacer()
                }
            }
        }
        .overlay(alignment: .top) {
            if exporter.isExporting {
                HStack(spacing: 10) {
                    ProgressView(value: exporter.progress)
                        .tint(Color(red: 0.48, green: 0.91, blue: 0.83))
                        .frame(width: 96)
                    Text(L10n.format("导出视频 %lld%%", Int64((exporter.progress * 100).rounded())))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.top, 10)
            }
        }
        .navigationTitle(L10n.format("%lld 年度回顾", Int64(year)))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { sharing = true } label: { Image(systemName: "square.and.arrow.up") }
                    .buttonStyle(ListeningCircleButtonStyle(size: 32, prominent: current != nil))
                    .accessibilityLabel(L10n.text("分享报告"))
                    .disabled(current == nil)
            }
        }
        .sheet(isPresented: $sharing) {
            if let current {
                ShareReportView(
                    report: current.report,
                    title: current.top.first.map { preferences.name(for: $0.0) } ?? String(year),
                    lifetime: current.report,
                    heading: "年度报告"
                )
            }
        }
        .sheet(item: $quickSharePayload) { payload in
            PosterQuickShareSheet(
                imageData: payload.data,
                preview: payload.image,
                title: "PodHours · \(year)",
                caption: payload.caption
            )
        }
        .alert(exporter.notice ?? singlePageNotice ?? "", isPresented: Binding(
            get: { exporter.notice != nil || singlePageNotice != nil },
            set: { if !$0 { exporter.notice = nil; singlePageNotice = nil } }
        )) {
            Button(L10n.text("好"), role: .cancel) {}
        }
        .task(id: request) { await calculate(request) }
        .onChange(of: years) { values in
            if let latest = values.first, !values.contains(year) { year = latest }
        }
        .task(id: year) {
            rank = nil
            if let value = try? await LeaderboardSync.annualRank(year: year), !Task.isCancelled {
                rank = value
            }
        }
    }

    private func auroraStoryBackground(paused: Bool) -> some View {
        let palette: [(Color, Color, Color)] = [
            (Color(red: 0.06, green: 0.14, blue: 0.28), Color(red: 0.04, green: 0.06, blue: 0.14), Color(red: 0.40, green: 0.88, blue: 0.80)),
            (Color(red: 0.12, green: 0.09, blue: 0.28), Color(red: 0.05, green: 0.06, blue: 0.14), Color(red: 0.68, green: 0.56, blue: 0.98)),
            (Color(red: 0.06, green: 0.18, blue: 0.24), Color(red: 0.08, green: 0.06, blue: 0.18), Color(red: 0.36, green: 0.78, blue: 0.98)),
            (Color(red: 0.18, green: 0.08, blue: 0.20), Color(red: 0.06, green: 0.05, blue: 0.12), Color(red: 0.96, green: 0.54, blue: 0.74)),
            (Color(red: 0.07, green: 0.16, blue: 0.22), Color(red: 0.12, green: 0.07, blue: 0.18), Color(red: 0.96, green: 0.79, blue: 0.42))
        ]
        let p = palette[pageIndex % palette.count]
        return ZStack {
            LinearGradient(colors: [p.0, p.1], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [p.2.opacity(paused ? 0.18 : 0.32), .clear],
                           center: .topTrailing, startRadius: 16, endRadius: 340)
            RadialGradient(colors: [p.2.opacity(paused ? 0.10 : 0.20), .clear],
                           center: .bottomLeading, startRadius: 12, endRadius: 300)
        }
        .animation(paused ? nil : .easeInOut(duration: 0.55), value: pageIndex)
    }

    private func storyCardShell<Content: View>(badge: String, title: String, @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.48, green: 0.91, blue: 0.83))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.12), in: Capsule())
                Text(title)
                    .font(.system(.title, design: .rounded, weight: .heavy))
                    .foregroundStyle(.white)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 32)
        }
    }

    private func overviewStoryPage(_ report: DeviceStats) -> some View {
        storyCardShell(badge: "\(year) · 01", title: L10n.text("全年聆听总览")) {
            Text(Fmt.hm(report.totalSeconds))
                .font(.system(size: 46, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(Color(red: 0.48, green: 0.91, blue: 0.83))
            HStack(spacing: 12) {
                storyStatPill(label: L10n.text("活跃天数"), value: "\(report.activeDayCount)")
                storyStatPill(label: L10n.text("佩戴次数"), value: "\(report.sessionCount)")
            }
            HStack(spacing: 12) {
                storyStatPill(label: L10n.text("平均音量"), value: String(format: "%.1f dB", report.avgDb))
                if let rank {
                    storyStatPill(label: L10n.text("年度榜单"), value: "#\(rank)")
                } else {
                    storyStatPill(label: L10n.text("日均时长"), value: Fmt.hm(report.dailyAvgSeconds))
                }
            }
        }
    }

    private func peakMonthStoryPage(_ report: DeviceStats) -> some View {
        let monthlyMap = Dictionary(uniqueKeysWithValues: report.monthly.map { ($0.month, $0.seconds) })
        let peakMonth = report.library.bestMonth
        let peakDay = report.library.longestDay
        return storyCardShell(badge: "\(year) · 02", title: L10n.text("最活跃月份与峰值")) {
            if let peakMonth {
                Text(Fmt.prettyMonth(peakMonth.month))
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.74, green: 0.64, blue: 1.0))
                Text(L10n.format("当月累计聆听 %@", Fmt.hm(peakMonth.seconds)))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.84))
            }
            if let peakDay {
                storyStatPill(label: L10n.text("全年单日最高"), value: "\(Fmt.prettyDay(peakDay.day)) · \(Fmt.hm(peakDay.seconds))")
            }
            ListeningBars(data: (1...12).map { m in
                ("\(m)", monthlyMap[String(format: "%04d-%02d", year, m), default: 0])
            }, height: 84)
            .environment(\.colorScheme, .dark)
        }
    }

    private func sessionRhythmStoryPage(_ report: DeviceStats) -> some View {
        let persona = ListeningPersona(stats: report)
        let busiest = ListeningPersona.busiestPart(report.library.hourlyTotals)
        return storyCardShell(badge: "\(year) · 03", title: L10n.text("最长沉浸与聆听节奏")) {
            if let longest = report.library.longestSession {
                Text(Fmt.hm(longest.duration))
                    .font(.system(size: 40, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color(red: 0.45, green: 0.85, blue: 1.0))
                Text(L10n.format("发生在 %@ · %@", Fmt.date(longest.start), longest.deviceName))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
            }
            if let streak = report.library.longestStreak {
                storyStatPill(label: L10n.text("最长连续佩戴"), value: "\(streak.days) \(L10n.text("天"))")
            }
            if let busiest {
                storyStatPill(label: L10n.text("黄金时段"),
                              value: "\(L10n.text(busiest.label)) · \(busiest.share.formatted(.percent.precision(.fractionLength(0))))")
            }
            Text("✦ \(persona.title)")
                .font(.headline)
                .foregroundStyle(Color(red: 0.98, green: 0.82, blue: 0.46))
        }
    }

    private func devicesStoryPage(_ report: DeviceStats, top: [(DeviceStats, Double)]) -> some View {
        let sum = max(1.0, top.reduce(0) { $0 + $1.1 })
        return storyCardShell(badge: "\(year) · 04", title: L10n.text("陪伴最久的耳机")) {
            if let first = top.first {
                Text(preferences.name(for: first.0))
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.98, green: 0.62, blue: 0.78))
                Text(L10n.format("全年陪伴 %@", Fmt.hm(first.1)))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.84))
            }
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(top.enumerated()), id: \.element.0.id) { idx, item in
                    let pct = item.1 / sum
                    HStack {
                        Text("#\(idx + 1)").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(.white.opacity(0.7))
                        Text(preferences.name(for: item.0)).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                        Spacer()
                        Text(Fmt.hm(item.1)).font(.caption.monospacedDigit()).foregroundStyle(.white.opacity(0.85))
                        Text(pct, format: .percent.precision(.fractionLength(0)))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color(red: 0.98, green: 0.62, blue: 0.78))
                    }
                    .padding(10)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func closingStoryPage(_ report: DeviceStats, top: [(DeviceStats, Double)]) -> some View {
        let quietShare = report.measuredSeconds > 0
            ? (report.library.volumeBuckets.prefix(3).map(\.seconds).reduce(0, +) / report.measuredSeconds) : 0
        return storyCardShell(badge: "\(year) · 05", title: L10n.text("音量印象与年度纪念")) {
            HStack(spacing: 12) {
                storyStatPill(label: L10n.text("全年平均音量"), value: String(format: "%.1f dB", report.avgDb))
                storyStatPill(label: L10n.text("<80 dB 占比"), value: quietShare.formatted(.percent.precision(.fractionLength(0))))
            }
            Text(L10n.text("可将整份年度回顾导出为 1080×1920 竖屏动画视频保存到相册，或把「极光流彩」设为日常背景。"))
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.80))

            Button {
                let slides = buildVideoSlides(report: report, top: top)
                exporter.exportVideo(year: year, slides: slides)
            } label: {
                Label(L10n.text(exporter.isExporting ? "正在导出竖屏视频…" : "保存为视频 (1080×1920)"),
                      systemImage: "film.stack")
                    .frame(maxWidth: .infinity)
            }
            .listeningActionStyle(prominent: true)
            .tint(Color(red: 0.48, green: 0.91, blue: 0.83))
            .disabled(exporter.isExporting)

            Button {
                preferences.auroraFlowPages = "today,report,devices"
                singlePageNotice = L10n.text("已将「极光流彩」设为概览、统计与设备页背景。")
            } label: {
                Label(L10n.text("将「极光流彩」设为背景"), systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
            }
            .listeningActionStyle()
            .tint(.white)
        }
    }

    private func storyStatPill(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption2).foregroundStyle(.white.opacity(0.72))
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func bottomStoryToolbar(current: AnnualSummary) -> some View {
        HStack(spacing: 8) {
            Button {
                Task { await saveCurrentPageImage(current: current) }
            } label: {
                Label(L10n.text("保存本页"), systemImage: "photo.badge.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .listeningActionStyle()
            .tint(.white)

            Button {
                shareCurrentPageImage(current: current)
            } label: {
                Label(L10n.text("分享本页"), systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .listeningActionStyle()
            .tint(.white)

            Button {
                let slides = buildVideoSlides(report: current.report, top: current.top)
                exporter.exportVideo(year: year, slides: slides)
            } label: {
                Label(L10n.text("保存视频"), systemImage: "video.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .listeningActionStyle(prominent: true)
            .tint(Color(red: 0.48, green: 0.91, blue: 0.83))
            .disabled(exporter.isExporting)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    @MainActor
    private func renderCurrentPagePoster(current: AnnualSummary) -> (data: Data, image: UIImage, caption: String)? {
        let slides = buildVideoSlides(report: current.report, top: current.top)
        let slide = slides[min(pageIndex, max(0, slides.count - 1))]
        let poster = VStack(alignment: .leading, spacing: 18) {
            Text("PodHours · \(year)").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.8))
            Text(slide.badge).font(.caption.weight(.semibold)).foregroundStyle(Color(red: 0.48, green: 0.91, blue: 0.83))
            Text(slide.title).font(.title.weight(.heavy)).foregroundStyle(.white)
            Text(slide.secondaryValue.isEmpty ? "\(slide.numericPrefix)\(Int(slide.numericTarget))\(slide.numericSuffix)" : slide.secondaryValue)
                .font(.system(size: 38, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(Color(red: 0.48, green: 0.91, blue: 0.83))
            ForEach(slide.lines, id: \.self) { line in
                Text("• \(line)").font(.subheadline).foregroundStyle(.white.opacity(0.86))
            }
            Spacer()
            Text("podhours.daipai.dev").font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .padding(28)
        .frame(width: 360, height: 640, alignment: .leading)
        .background(LinearGradient(colors: [
            Color(red: slide.topColorRGB.0, green: slide.topColorRGB.1, blue: slide.topColorRGB.2),
            Color(red: slide.bottomColorRGB.0, green: slide.bottomColorRGB.1, blue: slide.bottomColorRGB.2)
        ], startPoint: .topLeading, endPoint: .bottomTrailing))

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3
        guard let uiImage = renderer.uiImage, let data = uiImage.pngData() else { return nil }
        let caption = "🎧 PodHours \(year) · \(slide.title) · \(slide.secondaryValue) #PodHours"
        return (data, uiImage, caption)
    }

    @MainActor
    private func shareCurrentPageImage(current: AnnualSummary) {
        guard let rendered = renderCurrentPagePoster(current: current) else {
            singlePageNotice = L10n.text("无法生成本页图片。")
            return
        }
        quickSharePayload = QuickSharePayload(data: rendered.data, image: rendered.image, caption: rendered.caption)
    }

    @MainActor
    private func saveCurrentPageImage(current: AnnualSummary) async {
        let access = await AppPermissions.requestPhotoAccess()
        guard access == .authorized || access == .limited else {
            singlePageNotice = L10n.text("未获准添加照片。请在系统设置中允许后重试。")
            return
        }
        guard let rendered = renderCurrentPagePoster(current: current) else {
            singlePageNotice = L10n.text("无法生成本页图片。")
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let req = PHAssetCreationRequest.forAsset()
                req.addResource(with: .photo, data: rendered.data, options: nil)
            }
            singlePageNotice = L10n.text("当前回顾页已保存到相册。")
        } catch {
            singlePageNotice = L10n.text("保存失败，请重试。")
        }
    }

    private func buildVideoSlides(report: DeviceStats, top: [(DeviceStats, Double)]) -> [AnnualVideoSlide] {
        let totalHours = report.totalSeconds / 3600.0
        let peakMonth = report.library.bestMonth
        let peakDay = report.library.longestDay
        let longest = report.library.longestSession
        let persona = ListeningPersona(stats: report)
        let topNames = top.prefix(4).enumerated().map { "#\($0.offset + 1) \(preferences.name(for: $0.element.0)) · \(Fmt.hm($0.element.1))" }

        return [
            AnnualVideoSlide(
                badge: "\(year) · 01 / 05", title: L10n.text("全年聆听总时长"),
                numericPrefix: "", numericTarget: totalHours, numericSuffix: " h",
                secondaryValue: Fmt.hm(report.totalSeconds),
                lines: [
                    L10n.format("活跃聆听 %lld 天", Int64(report.activeDayCount)),
                    L10n.format("全年佩戴 %lld 次", Int64(report.sessionCount)),
                    rank.map { L10n.format("年度全球排行 #%lld", Int64($0)) } ?? L10n.format("日均聆听 %@", Fmt.hm(report.dailyAvgSeconds))
                ],
                topColorRGB: (0.06, 0.14, 0.28), bottomColorRGB: (0.04, 0.06, 0.14), accentRGB: (0.48, 0.91, 0.83)
            ),
            AnnualVideoSlide(
                badge: "\(year) · 02 / 05", title: L10n.text("最活跃月份"),
                numericPrefix: "", numericTarget: (peakMonth?.seconds ?? 0) / 3600.0, numericSuffix: " h",
                secondaryValue: peakMonth.map { Fmt.prettyMonth($0.month) } ?? String(year),
                lines: [
                    peakMonth.map { L10n.format("单月峰值 %@", Fmt.hm($0.seconds)) } ?? "",
                    peakDay.map { L10n.format("单日最高 %@ · %@", Fmt.prettyDay($0.day), Fmt.hm($0.seconds)) } ?? ""
                ].filter { !$0.isEmpty },
                topColorRGB: (0.12, 0.09, 0.28), bottomColorRGB: (0.05, 0.06, 0.14), accentRGB: (0.72, 0.62, 1.0)
            ),
            AnnualVideoSlide(
                badge: "\(year) · 03 / 05", title: L10n.text("最长沉浸体验"),
                numericPrefix: "", numericTarget: (longest?.duration ?? 0) / 60.0, numericSuffix: " min",
                secondaryValue: longest.map { Fmt.hm($0.duration) } ?? "—",
                lines: [
                    longest.map { "\(Fmt.date($0.start)) · \($0.deviceName)" } ?? "",
                    report.library.longestStreak.map { L10n.format("最长连续佩戴 %lld 天", Int64($0.days)) } ?? "",
                    "✦ \(persona.title)"
                ].filter { !$0.isEmpty },
                topColorRGB: (0.06, 0.18, 0.24), bottomColorRGB: (0.08, 0.06, 0.18), accentRGB: (0.42, 0.82, 1.0)
            ),
            AnnualVideoSlide(
                badge: "\(year) · 04 / 05", title: L10n.text("年度常用耳机"),
                numericPrefix: "", numericTarget: (top.first?.1 ?? 0) / 3600.0, numericSuffix: " h",
                secondaryValue: top.first.map { preferences.name(for: $0.0) } ?? L10n.text("全部耳机"),
                lines: topNames,
                topColorRGB: (0.18, 0.08, 0.20), bottomColorRGB: (0.06, 0.05, 0.12), accentRGB: (0.96, 0.56, 0.76)
            ),
            AnnualVideoSlide(
                badge: "\(year) · 05 / 05", title: L10n.text("音量印象与护耳"),
                numericPrefix: "", numericTarget: report.avgDb, numericSuffix: " dB",
                secondaryValue: String(format: "%.1f dB(A)", report.avgDb),
                lines: [
                    L10n.format("全年平均声压 %.1f dB(A)", report.avgDb),
                    L10n.format("≥80 dB 占比 %.0f%%", report.ge80Percent),
                    L10n.text("感谢每一段声音陪伴，来年继续温和聆听。")
                ],
                topColorRGB: (0.07, 0.16, 0.22), bottomColorRGB: (0.12, 0.07, 0.18), accentRGB: (0.96, 0.79, 0.42)
            )
        ]
    }

    private func calculate(_ request: Request) async {
        guard summary?.request != request else { return }
        let engine = self.engine
        let devices = self.devices
        let combined = self.combined
        let result = await Task.detached(priority: .userInitiated) {
            let start = engine.calendar.date(from: DateComponents(year: request.year, month: 1, day: 1))!
            let end = engine.calendar.date(byAdding: .year, value: 1, to: start)!
            let range = start..<end
            let report = engine.report(for: combined, in: range)
            let top = devices.map { ($0, engine.seconds(for: $0, in: range)) }
                .filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
            return AnnualSummary(request: request, report: report, top: Array(top.prefix(5)))
        }.value
        guard !Task.isCancelled else { return }
        summary = result
    }
}
