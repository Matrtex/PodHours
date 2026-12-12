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
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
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
        .controlSize(.large)
        .padding()
        .background(.regularMaterial)
        .alert(saveNotice ?? "", isPresented: Binding(
            get: { saveNotice != nil },
            set: { if !$0 { saveNotice = nil } }
        )) {
            Button(L10n.text("关闭"), role: .cancel) {}
        }
    }

    @MainActor
    private func saveToPhotos() async {
        defer { saving = false }
        // 从用户主动保存进入，只请求向照片图库添加文件的权限。
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let access = status == .notDetermined ? await PHPhotoLibrary.requestAuthorization(for: .addOnly) : status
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
    @State private var ratio = CardRatio.story
    @State private var style = CardStyle.theme
    @State private var hideDevice = true
    @State private var includesPersona = true
    @State private var language = L10n.language
    @State private var renderedCard: RenderedCard?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private enum CardStyle: String, Identifiable, CaseIterable {
        case theme, blue, plum, ink
        var id: Self { self }
        var colors: [Color] {
            switch self {
            case .theme: return [ListeningTheme.accent.opacity(0.34), ListeningTheme.accent.opacity(0.12)]
            case .blue: return [Color(red: 0.12, green: 0.26, blue: 0.55), Color(red: 0.05, green: 0.12, blue: 0.25)]
            case .plum: return [Color(red: 0.36, green: 0.20, blue: 0.48), Color(red: 0.18, green: 0.10, blue: 0.24)]
            case .ink: return [Color(white: 0.24), Color(white: 0.07)]
            }
        }
    }

    private enum CardRatio: String, CaseIterable, Identifiable {
        case square = "1:1", portrait = "3:4", story = "9:16"
        var id: Self { self }
        var height: CGFloat {
            switch self {
            case .square: return 360
            case .portrait: return 480
            case .story: return 640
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

    var body: some View {
        let request = CardRequest(ratio: ratio, style: style, hidesDevice: hideDevice,
                                  includesPersona: includesPersona, language: language, colorScheme: colorScheme)
        let activeCard = renderedCard.flatMap { $0.request == request ? $0 : nil }
        return NavigationStack {
            ListeningPage {
                Picker(L10n.text("图片比例"), selection: $ratio) {
                    ForEach(CardRatio.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L10n.text("分享卡样式"), selection: $style) {
                    Text(L10n.text("主题")).tag(CardStyle.theme)
                    Text(L10n.text("钴蓝")).tag(CardStyle.blue)
                    Text(L10n.text("暮紫")).tag(CardStyle.plum)
                    Text(L10n.text("墨黑")).tag(CardStyle.ink)
                }
                Toggle(L10n.text("隐藏设备名称"), isOn: $hideDevice)
                Toggle(L10n.text("包含聆听画像"), isOn: $includesPersona)
                Picker(L10n.text("分享卡语言"), selection: $language) {
                    ForEach(L10n.languages, id: \.code) { language in
                        Text(language.label).tag(language.code)
                    }
                }
                if let activeCard {
                    Image(uiImage: activeCard.preview).resizable().scaledToFit()
                        .frame(maxWidth: 340).frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .accessibilityLabel(L10n.text("分享卡预览"))
                }
                ShareLink(item: csv, preview: SharePreview("PodsStats.csv")) {
                    Label(L10n.text("导出每日汇总 CSV"), systemImage: "tablecells")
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
                    Button(L10n.text("关闭")) { dismiss() }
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
        let card = VStack(alignment: .leading, spacing: 15) {
            Label("PodsStats", systemImage: "headphones").font(.headline)
            Spacer()
            Text(headline).font(.title2.weight(.semibold))
            Text(Fmt.hm(report.totalSeconds))
                .font(.system(size: 46, weight: .bold, design: .rounded)).minimumScaleFactor(0.55).lineLimit(1)
            if !request.hidesDevice { Text(title).font(.headline).lineLimit(1) }
            Text(range).font(.footnote).foregroundStyle(.white.opacity(0.8))
            if request.includesPersona {
                Text(persona.title).font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            Spacer()
            HStack(spacing: 22) {
                stat(L10n.text("佩戴次数", language: request.language), "\(report.sessionCount)")
                stat(L10n.text("活跃天数", language: request.language), "\(report.activeDayCount)")
                stat(L10n.text("平均音量", language: request.language), String(format: "%.1f dB", report.avgDb))
            }
        }
        .padding(28)
        .frame(width: 360, height: request.ratio.height, alignment: .leading)
        .foregroundStyle(.white)
        .background {
            ZStack {
                Color(white: 0.055)
                LinearGradient(colors: request.style.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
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

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit().lineLimit(1)
            Text(label).font(.caption).foregroundStyle(.white.opacity(0.76))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
