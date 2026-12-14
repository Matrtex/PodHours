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
    @State private var saving = false
    @State private var saveNotice: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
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
        .controlSize(.large)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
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
    private enum CardStyle: String, Identifiable, CaseIterable {
        case aurora, christmas, matrix, deviceCard, winterFrost, vinyl
        var id: Self { self }

        var title: String {
            switch self {
            case .aurora: return L10n.text("暗夜极光")
            case .christmas: return L10n.text("圣诞夜")
            case .matrix: return L10n.text("LED 点阵")
            case .deviceCard: return L10n.text("设备档案")
            case .winterFrost: return L10n.text("冬日霜雪")
            case .vinyl: return L10n.text("黑胶唱片")
            }
        }

        var colors: [Color] {
            switch self {
            case .aurora: return [Color(red: 0.08, green: 0.22, blue: 0.38), Color(red: 0.06, green: 0.08, blue: 0.16)]
            case .christmas: return [Color(red: 0.03, green: 0.13, blue: 0.08), Color(red: 0.17, green: 0.04, blue: 0.07)]
            case .matrix: return [Color(red: 0.11, green: 0.13, blue: 0.24), Color(red: 0.04, green: 0.05, blue: 0.09)]
            case .deviceCard: return [ListeningTheme.accent.opacity(0.38), Color(red: 0.07, green: 0.09, blue: 0.14)]
            case .winterFrost: return [Color(red: 0.85, green: 0.92, blue: 0.98), Color(red: 0.65, green: 0.81, blue: 0.94)]
            case .vinyl: return [Color(red: 0.15, green: 0.13, blue: 0.10), Color(red: 0.05, green: 0.04, blue: 0.04)]
            }
        }

        var accent: Color {
            switch self {
            case .aurora: return Color(red: 0.48, green: 0.91, blue: 0.83)
            case .christmas: return Color(red: 0.97, green: 0.79, blue: 0.43)
            case .matrix: return Color(red: 0.72, green: 0.65, blue: 1.0)
            case .deviceCard: return ListeningTheme.accent
            case .winterFrost: return Color(red: 0.06, green: 0.36, blue: 0.66)
            case .vinyl: return Color(red: 0.94, green: 0.77, blue: 0.48)
            }
        }

        var textColor: Color {
            self == .winterFrost ? Color(red: 0.06, green: 0.14, blue: 0.22) : .white
        }
    }

    private enum CardRatio: String, CaseIterable, Identifiable {
        case square = "1:1", portrait = "3:4", story = "9:16"
        var id: Self { self }
        var height: CGFloat {
            switch self {
            case .square: return 380
            case .portrait: return 500
            case .story: return 650
            }
        }
    }

    private struct CardRequest: Equatable {
        let ratio: CardRatio
        let style: CardStyle
        let hidesDevice: Bool
        let includesPersona: Bool
        let language: String
        let colorScheme: ColorScheme
    }

    private struct RenderedCard {
        let request: CardRequest
        let image: ReportImage
        let preview: UIImage
    }

    @State private var ratio = CardRatio.story
    @State private var style = CardStyle.aurora
    @State private var hideDevice = false
    @State private var includesPersona = true
    @State private var language = L10n.followAppLanguageCode
    @State private var renderedCard: RenderedCard?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var preferences: Preferences

    var body: some View {
        let effectiveLanguage = language == L10n.followAppLanguageCode
            ? preferences.resolvedLanguage
            : L10n.resolvedLanguage(language)
        let request = CardRequest(ratio: ratio, style: style, hidesDevice: hideDevice,
                                  includesPersona: includesPersona, language: effectiveLanguage, colorScheme: colorScheme)
        let activeCard = renderedCard.flatMap { $0.request == request ? $0 : nil }
        return NavigationStack {
            ListeningPage {
                VStack(alignment: .leading, spacing: 0) {
                    ListeningGlassMenuPicker(
                        title: L10n.text("图片比例"),
                        selection: $ratio,
                        options: CardRatio.allCases
                    ) { $0.rawValue }
                    ListeningSettingsDivider()
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.text("分享卡样式"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(ListeningTheme.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(CardStyle.allCases) { item in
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
                    ReportPosterActions(image: activeCard.image, title: "PodsStats", preview: activeCard.preview)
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
            renderImage(for: request)
        }
    }

    private var csv: ReportCSV {
        let library = report.library
        let cells = library.dailyTotals.keys.sorted().map { key in
            let duration = library.dailyTotals[key, default: 0]
            let dailyDB = library.avgDb(onDay: key).map { String(format: "%.2f", $0) } ?? ""
            return "\(key),\(String(format: "%.2f", duration)),\(dailyDB)"
        }
        let csv = (["date,listening_seconds,average_db"] + cells).joined(separator: "\r\n") + "\r\n"
        return ReportCSV(data: Data(csv.utf8))
    }

    @MainActor
    private func renderImage(for request: CardRequest) {
        let locale = Locale(identifier: request.language)
        let headline = L10n.text(heading, language: request.language)
        let persona = ListeningPersona(stats: lifetime, language: request.language)
        let range = [report.first, report.last].compactMap { $0 }.map {
            $0.formatted(.dateTime.year().month(.abbreviated).day().locale(locale))
        }.joined(separator: " – ")
        let trendPoints: [GlowTrendChart.Point] = report.library.dailyTotals.keys.sorted().suffix(18).enumerated().map { idx, k in
            GlowTrendChart.Point(id: idx, label: String(k.suffix(5)), value: report.library.dailyTotals[k, default: 0])
        }
        let modelName = !request.hidesDevice ? (preferences.model(for: report) ?? report.model) : nil
        let devicePhoto = modelName.flatMap { HeadphoneCatalog.product(for: $0)?.photo?.image(maxPixelSize: 320) }
        let accent = request.style.accent
        let ink = request.style.textColor
        let muted = ink.opacity(0.72)

        let card = ZStack {
            LinearGradient(colors: request.style.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [accent.opacity(0.35), .clear], center: .topTrailing, startRadius: 10, endRadius: 240)
            RadialGradient(colors: [accent.opacity(0.18), .clear], center: .bottomLeading, startRadius: 10, endRadius: 220)

            if request.style == .vinyl {
                Circle()
                    .strokeBorder(accent.opacity(0.16), lineWidth: 1.5)
                    .frame(width: 240, height: 240)
                    .offset(x: 130, y: -150)
            } else if request.style == .matrix {
                StarHaloRing(tint: accent, highlight: .white, animated: false, size: 220)
                    .opacity(0.55)
                    .offset(x: 90, y: -80)
            } else if request.style == .christmas {
                RadialGradient(colors: [Color(red: 0.90, green: 0.18, blue: 0.24).opacity(0.32), .clear],
                               center: UnitPoint(x: 0.86, y: 0.16), startRadius: 8, endRadius: 230)
                RadialGradient(colors: [Color(red: 0.14, green: 0.62, blue: 0.36).opacity(0.28), .clear],
                               center: UnitPoint(x: 0.15, y: 0.85), startRadius: 8, endRadius: 240)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        ChristmasTreeOrnamentView(height: 112, showGifts: true, animated: false, interactive: false)
                            .opacity(0.92)
                            .padding(.trailing, 20)
                            .padding(.bottom, 18)
                    }
                }
            }

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder((request.style == .christmas ? accent : ink).opacity(request.style == .christmas ? 0.34 : 0.18), lineWidth: 1)
                .padding(14)

            VStack(alignment: .leading, spacing: request.ratio == .square ? 10 : 14) {
                HStack {
                    Label("PodHours", systemImage: "headphones")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ink)
                    Spacer()
                    Text(headline)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(accent.opacity(0.18), in: Capsule())
                }

                if !request.hidesDevice {
                    HStack(spacing: 12) {
                        if let devicePhoto {
                            Image(decorative: devicePhoto, scale: 1)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 48, height: 48)
                                .padding(6)
                                .background(ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title)
                                .font(.headline)
                                .foregroundStyle(ink)
                                .lineLimit(1)
                            if !range.isEmpty {
                                Text(range).font(.caption2).foregroundStyle(muted)
                            }
                        }
                    }
                } else if !range.isEmpty {
                    Text(range).font(.caption).foregroundStyle(muted)
                }

                Spacer(minLength: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text("累计聆听时长", language: request.language))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(muted)
                    MatrixDurationDisplay(
                        seconds: report.totalSeconds,
                        tint: ink,
                        accent: accent,
                        dotSize: request.ratio == .square ? 3.8 : 4.5,
                        usesMatrix: request.style == .matrix || request.style == .aurora
                    )
                    if request.includesPersona {
                        Text("✦ \(persona.title)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(accent)
                            .lineLimit(1)
                    }
                }

                if trendPoints.count >= 2 && request.ratio != .square {
                    GlowTrendChart(points: trendPoints, tint: accent, highlight: ink, height: 74)
                }

                Spacer(minLength: 4)

                HStack(spacing: 10) {
                    statCard(L10n.text("佩戴次数", language: request.language), "\(report.sessionCount)", ink: ink, muted: muted)
                    statCard(L10n.text("活跃天数", language: request.language), "\(report.activeDayCount)", ink: ink, muted: muted)
                    statCard(L10n.text("平均音量", language: request.language), String(format: "%.1f dB", report.avgDb), ink: ink, muted: muted)
                }

                HStack {
                    Text("podhours.daipai.dev")
                    Spacer()
                    Text("On-Device Privacy")
                }
                .font(.caption2)
                .foregroundStyle(muted.opacity(0.8))
            }
            .padding(26)
        }
        .frame(width: 360, height: request.ratio.height, alignment: .leading)

        let renderer = ImageRenderer(content: card
            .environment(\.locale, locale)
            .environment(\.layoutDirection, L10n.isRightToLeft(request.language) ? .rightToLeft : .leftToRight)
            .environment(\.colorScheme, request.colorScheme)
            .environment(\.dynamicTypeSize, .large))
        renderer.scale = 3
        guard !Task.isCancelled,
              let preview = renderer.uiImage, let data = preview.pngData() else { return }
        // 只展示与当前选项匹配的图片，切换隐私选项时不会分享上一张海报。
        renderedCard = RenderedCard(request: request, image: ReportImage(data: data), preview: preview)
    }

    private func statCard(_ label: String, _ value: String, ink: Color, muted: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.subheadline.weight(.bold)).monospacedDigit().foregroundStyle(ink).lineLimit(1)
            Text(label).font(.caption2).foregroundStyle(muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
