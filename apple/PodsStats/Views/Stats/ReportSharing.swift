// 报告与排行榜多主题高清海报渲染与相册导出。

import CoreTransferable
import Photos
import SwiftUI
import UniformTypeIdentifiers

struct ListeningPersona {
    struct Trait: Identifiable {
        let id: String
        let label: String
        let value: String
        let fraction: Double
    }

    let title: String
    let traits: [Trait]

    init(stats: DeviceStats, language: String = L10n.language) {
        func text(_ key: String) -> String { L10n.text(key, language: language) }
        let hours = stats.library.hourlyTotals
        let night = (Array(22..<24) + Array(0..<6)).reduce(0.0) { $0 + hours[$1, default: 0] }
        let nightShare = night / max(1, stats.totalSeconds)
        let presence = min(1, stats.dailyAvgSeconds / max(1, stats.activeDayAverage))
        let duration = stats.avgSessionSeconds
        let regular = stats.activeDayCount >= 10 && presence >= 0.7
        let deep = duration >= 40 * 60
        let nocturnal = nightShare >= 0.30
        let quiet = stats.avgDb < 70
        if stats.activeDayCount >= 7 && stats.avgDb >= 85 {
            title = text("高音量常客")
        } else if stats.activeDayCount >= 7 && stats.dailyAvgSeconds >= 6 * 3600 {
            title = text("全天候听众")
        } else if (stats.library.longestStreak?.days ?? 0) >= 365 {
            title = text("长跑听众")
        } else {
            title = text(nocturnal ? "夜间听众" : "白天听众") + " · "
                + text(deep ? "长听" : "短听") + " · " + text(regular ? "规律" : "随心")
                + " · " + text(quiet ? "轻声" : "响亮")
        }
        traits = [
            Trait(id: "night", label: L10n.text("夜间时长占比"), value: nightShare.formatted(.percent.precision(.fractionLength(0))), fraction: nightShare),
            Trait(id: "session", label: L10n.text("平均每次"), value: Fmt.hm(duration), fraction: min(1, duration / 4800)),
            Trait(id: "presence", label: L10n.text("活跃天数占比"), value: presence.formatted(.percent.precision(.fractionLength(0))), fraction: presence),
            Trait(id: "volume", label: L10n.text("平均音量"), value: String(format: "%.1f dB", stats.avgDb),
                  fraction: max(0, min(1, (stats.avgDb - 50) / 40)))
        ]
    }

    static func busiestPart(_ hours: [Int: Double]) -> (label: String, share: Double)? {
        parts(hours).max { $0.share < $1.share }
    }

    static func parts(_ hours: [Int: Double]) -> [(label: String, share: Double)] {
        let parts = [("清晨", 5..<9), ("上午", 9..<12), ("中午", 12..<14),
                     ("下午", 14..<18), ("晚间", 18..<23), ("深夜", 23..<29)]
        let total = hours.values.reduce(0, +)
        guard total > 0 else { return [] }
        return parts.map { label, interval in
            (label, interval.reduce(0.0) { $0 + hours[$1 % 24, default: 0] } / total)
        }
    }
}

struct PersonaPanel: View {
    let stats: DeviceStats

    var body: some View {
        let persona = ListeningPersona(stats: stats)
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("聆听画像")).font(.headline)
            Text(persona.title).font(.title3.weight(.bold))
            Text(L10n.text("依据该设备全部历史，仅描述聆听习惯。"))
                .font(.caption).foregroundStyle(ListeningTheme.secondary)
            ForEach(persona.traits) { trait in
                HStack {
                    Text(trait.label)
                    Spacer()
                    Text(trait.value).monospacedDigit()
                }
                .font(.subheadline)
                ProgressView(value: trait.fraction).accessibilityHidden(true)
            }
        }
        .listeningPanel()
    }
}

struct VolumeScale: View {
    let db: Double
    var body: some View {
        let position = max(0, min(1, (db - 40) / 60))
        VStack(spacing: 7) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    LinearGradient(colors: [ListeningTheme.accent, .teal, ListeningTheme.warning, .red],
                                   startPoint: .leading, endPoint: .trailing)
                        .clipShape(Capsule()).frame(height: 6)
                    Circle().fill(.white).overlay { Circle().strokeBorder(.black.opacity(0.55), lineWidth: 1) }
                        .frame(width: 12, height: 12).offset(x: (geometry.size.width - 12) * position)
                }
            }
            .frame(height: 12)
            GeometryReader { geometry in
                ForEach([40, 70, 80, 85, 100], id: \.self) { mark in
                    Text("\(mark)").position(x: 9 + (geometry.size.width - 18) * CGFloat(mark - 40) / 60, y: 7)
                }
            }
            .frame(height: 14)
            .font(.caption2.monospacedDigit()).foregroundStyle(ListeningTheme.secondary)
        }
        .accessibilityHidden(true)
    }
}

struct ReportImage: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.data }
            .suggestedFileName("PodsStats.png")
    }
}

struct ReportPosterActions: View {
    let image: ReportImage
    let title: String
    let preview: UIImage
    var caption: String = ""
    @State private var saving = false
    @State private var saveNotice: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 10) {
            PosterSocialShareStrip(imageData: image.data, preview: preview, caption: caption) { msg in
                saveNotice = msg
            }
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(spacing: 8) { actions }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) { actions }
                        VStack(spacing: 8) { actions }
                    }
                }
            }
        }
        .controlSize(.large)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Divider().opacity(0.6)
        }
        .alert(saveNotice ?? "", isPresented: Binding(
            get: { saveNotice != nil },
            set: { if !$0 { saveNotice = nil } }
        )) {
            Button(L10n.text("关闭"), role: .cancel) {}
        }
    }

    @ViewBuilder
    private var actions: some View {
        Button {
            saving = true
            Task { await saveToPhotos() }
        } label: {
            Group {
                if saving {
                    ProgressView(L10n.text("正在保存…"))
                } else {
                    Label(L10n.text("保存到相册"), systemImage: "arrow.down.to.line")
                }
            }
            .frame(maxWidth: .infinity)
        }
        .listeningActionStyle()
        .disabled(saving)
        ShareLink(item: image, preview: SharePreview(title, image: Image(uiImage: preview))) {
            Label(L10n.text("分享图片"), systemImage: "square.and.arrow.up")
                .frame(maxWidth: .infinity)
        }
        .listeningActionStyle(prominent: true)
    }

    @MainActor
    private func saveToPhotos() async {
        defer { saving = false }
        // 从用户主动保存进入，只请求向照片图库添加文件的权限。
        let access = await AppPermissions.requestPhotoAccess()
        guard access == .authorized || access == .limited else {
            saveNotice = L10n.text("未获准添加照片。请在系统设置中允许后重试。")
            return
        }
        let data = image.data
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }
            saveNotice = L10n.text("已保存到相册。")
        } catch {
            saveNotice = L10n.text("无法保存图片，请重试。")
        }
    }
}

private struct ReportCSV: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { $0.data }
            .suggestedFileName("PodsStats.csv")
    }
}

struct ShareReportView: View {
    let report: DeviceStats
    let title: String
    let lifetime: DeviceStats
    var heading = "聆听报告"

    private struct CardRequest: Equatable {
        let ratio: ShareCardRatio
        let style: ShareCardStyle
        let scope: ShareDateScope
        let hidesDevice: Bool
        let includesPersona: Bool
        let language: String
        let colorScheme: ColorScheme
    }

    private struct RenderedCard {
        let request: CardRequest
        let image: ReportImage
        let preview: UIImage
        let caption: String
    }

    @State private var ratio = ShareCardRatio.story
    @State private var style = ShareCardStyle.collector
    @State private var scope = ShareDateScope.current
    @State private var hideDevice = false
    @State private var includesPersona = true
    @State private var language = L10n.followAppLanguageCode
    @State private var renderedCard: RenderedCard?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var preferences: Preferences

    private var scopedReport: DeviceStats {
        let engine = StatsEngine()
        let cal = engine.calendar
        let anchorDate = lifetime.last ?? Date()
        let endDay = cal.startOfDay(for: anchorDate)
        let end = cal.date(byAdding: .day, value: 1, to: endDay) ?? anchorDate
        switch scope {
        case .current: return report
        case .all: return lifetime
        case .today:
            return engine.report(for: lifetime, in: endDay..<end)
        case .week:
            let start = cal.date(byAdding: .day, value: -7, to: end) ?? endDay
            return engine.report(for: lifetime, in: start..<end)
        case .month:
            let start = cal.date(byAdding: .day, value: -30, to: end) ?? endDay
            return engine.report(for: lifetime, in: start..<end)
        }
    }

    var body: some View {
        let effectiveLanguage = language == L10n.followAppLanguageCode
            ? preferences.resolvedLanguage
            : L10n.resolvedLanguage(language)
        let request = CardRequest(ratio: ratio, style: style, scope: scope, hidesDevice: hideDevice,
                                  includesPersona: includesPersona, language: effectiveLanguage, colorScheme: colorScheme)
        let activeCard = renderedCard.flatMap { $0.request == request ? $0 : nil }
        return NavigationStack {
            ListeningPage {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.text("统计范围"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(ListeningTheme.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ShareDateScope.allCases) { item in
                                    let selected = scope == item
                                    Button {
                                        scope = item
                                    } label: {
                                        Text(item.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(selected ? ListeningTheme.text : ListeningTheme.secondary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .listeningGlassControl(tint: ListeningTheme.mint, selected: selected, interactive: true)
                                    }
                                    .buttonStyle(ListeningPressStyle())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    .padding(.vertical, 8)
                    ListeningSettingsDivider()
                    ListeningGlassMenuPicker(
                        title: L10n.text("图片比例"),
                        selection: $ratio,
                        options: ShareCardRatio.allCases
                    ) { $0.rawValue }
                    ListeningSettingsDivider()
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.text("分享卡样式"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(ListeningTheme.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ShareCardStyle.allCases) { item in
                                    let selected = style == item
                                    Button {
                                        style = item
                                    } label: {
                                        Text(item.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(selected ? ListeningTheme.text : ListeningTheme.secondary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .listeningGlassControl(tint: item.accent, selected: selected, interactive: true)
                                    }
                                    .buttonStyle(ListeningPressStyle())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    .padding(.vertical, 10)
                    ListeningSettingsDivider()
                    ListeningSettingsToggle(title: L10n.text("隐藏设备名称"), isOn: $hideDevice)
                    ListeningSettingsDivider()
                    ListeningSettingsToggle(title: L10n.text("包含聆听画像"), isOn: $includesPersona)
                    ListeningSettingsDivider()
                    ListeningLanguagePicker(title: L10n.text("分享卡语言"), selection: $language, autoOption: .followApp)
                }
                .listeningPanel()

                if let activeCard {
                    Image(uiImage: activeCard.preview).resizable().scaledToFit()
                        .frame(maxWidth: 340).frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: Color.black.opacity(0.28), radius: 18, y: 8)
                        .gesture(
                            DragGesture(minimumDistance: 36)
                                .onEnded { value in
                                    let all = ShareCardStyle.allCases
                                    guard let idx = all.firstIndex(of: style) else { return }
                                    if value.translation.width < -36 {
                                        style = all[(idx + 1) % all.count]
                                    } else if value.translation.width > 36 {
                                        style = all[(idx - 1 + all.count) % all.count]
                                    }
                                }
                        )
                        .accessibilityLabel(L10n.text("分享卡预览"))
                }
                ShareLink(item: csv, preview: SharePreview("PodsStats.csv")) {
                    Label(L10n.text("导出每日汇总 CSV"), systemImage: "tablecells")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let activeCard {
                    ReportPosterActions(
                        image: activeCard.image,
                        title: "PodsStats",
                        preview: activeCard.preview,
                        caption: activeCard.caption
                    )
                }
            }
            .navigationTitle(L10n.text("分享报告"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("关闭"))
                }
            }
        }
        .task(id: request) {
            await renderImage(for: request)
        }
    }

    private var csv: ReportCSV {
        let library = scopedReport.library
        let cells = library.dailyTotals.keys.sorted().map { key in
            let duration = library.dailyTotals[key, default: 0]
            let dailyDB = library.avgDb(onDay: key).map { String(format: "%.2f", $0) } ?? ""
            return "\(key),\(String(format: "%.2f", duration)),\(dailyDB)"
        }
        let csv = (["date,listening_seconds,average_db"] + cells).joined(separator: "\r\n") + "\r\n"
        return ReportCSV(data: Data(csv.utf8))
    }

    @MainActor
    private func renderImage(for request: CardRequest) async {
        let targetReport = scopedReport
        let locale = Locale(identifier: request.language)
        let headline = L10n.text(heading, language: request.language)
        let persona = ListeningPersona(stats: lifetime, language: request.language)
        let rangeText = [targetReport.first, targetReport.last].compactMap { $0 }.map {
            $0.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
        }.joined(separator: " – ")

        var devicePhoto: UIImage?
        if !request.hidesDevice {
            if !targetReport.id.isEmpty, let bytes = await HeadphonePhotoStore.load(targetReport.id) {
                devicePhoto = UIImage(data: bytes)
            }
            if devicePhoto == nil {
                let modelName = preferences.model(for: targetReport) ?? targetReport.model
                if let cg = HeadphoneCatalog.product(for: modelName)?.photo?.image(maxPixelSize: 420) {
                    devicePhoto = UIImage(cgImage: cg)
                }
            }
        }

        let card = SharePosterCanvas(
            report: targetReport,
            title: title,
            headline: headline,
            personaTitle: persona.title,
            rangeText: rangeText,
            style: request.style,
            ratio: request.ratio,
            hidesDevice: request.hidesDevice,
            includesPersona: request.includesPersona,
            language: request.language,
            devicePhoto: devicePhoto
        )

        let renderer = ImageRenderer(content: card
            .environment(\.locale, locale)
            .environment(\.layoutDirection, L10n.isRightToLeft(request.language) ? .rightToLeft : .leftToRight)
            .environment(\.colorScheme, request.colorScheme)
            .environment(\.dynamicTypeSize, .large))
        renderer.scale = 3
        guard !Task.isCancelled,
              let preview = renderer.uiImage, let data = preview.pngData() else { return }
        let shareCaption = "🎧 \(headline) · \(persona.title) · \(Fmt.hm(targetReport.totalSeconds)) #PodHours"
        // 只展示与当前选项匹配的图片，切换隐私选项时不会分享上一张海报。
        renderedCard = RenderedCard(
            request: request,
            image: ReportImage(data: data),
            preview: preview,
            caption: shareCaption
        )
    }
}
