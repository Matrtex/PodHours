// iPod touch (iOS 15.0+) 原生轻量化客户端：专为 4 英寸 320pt 经典小屏、3.5mm 有线/蓝牙音频路由与 A10 低内存设备打造。

import SwiftUI
import UniformTypeIdentifiers

@main
struct PodsStatsTouchApp: App {
    var body: some Scene {
        WindowGroup {
            TouchRootView()
        }
    }
}

/// 面向 iPod touch 经典外观的紧凑主题配色。
enum TouchTheme: String, CaseIterable, Identifiable {
    case spaceGray = "深空灰"
    case glacierBlue = "冰川蓝"
    case silver = "经典银白"
    case christmas = "圣诞夜"

    var id: String { rawValue }

    var isLight: Bool { self == .silver }

    var background: Color {
        switch self {
        case .spaceGray: return Color(red: 0.06, green: 0.08, blue: 0.11)
        case .glacierBlue: return Color(red: 0.06, green: 0.12, blue: 0.21)
        case .silver: return Color(red: 0.94, green: 0.96, blue: 0.98)
        case .christmas: return Color(red: 0.04, green: 0.12, blue: 0.08)
        }
    }

    var card: Color {
        isLight ? Color.white.opacity(0.92) : Color.white.opacity(0.08)
    }

    var text: Color { isLight ? Color(red: 0.08, green: 0.12, blue: 0.18) : .white }
    var muted: Color { isLight ? Color(red: 0.35, green: 0.42, blue: 0.50) : Color.white.opacity(0.68) }

    var accent: Color {
        switch self {
        case .spaceGray: return Color(red: 0.34, green: 0.85, blue: 0.74)
        case .glacierBlue: return Color(red: 0.44, green: 0.76, blue: 1.00)
        case .silver: return Color(red: 0.08, green: 0.44, blue: 0.78)
        case .christmas: return Color(red: 0.97, green: 0.79, blue: 0.43)
        }
    }

    var uiAccent: UIColor { UIColor(accent) }
}

private final class TouchStore: ObservableObject {
    @Published var computed: StatsEngine.Computed?
    @Published var outputs: [AudioOutput] = []
    @Published var sourceLabel = "尚未加载记录"
    @Published var loading = false
    @Published var notice: String?

    private let reader = HealthKitReader()
    private let engine = StatsEngine()

    @MainActor
    func bootstrap() async {
        refreshAudioOutputs()
        if let saved = try? HealthExport.restore(), !saved.samples.isEmpty {
            apply(samples: saved.samples, label: "已缓存健康导出")
            return
        }
        if UserDefaults.standard.bool(forKey: "touch.forceSample") {
            loadSampleData()
            return
        }
        await loadFromHealthKit()
    }

    @MainActor
    func refreshAudioOutputs() {
        if case let .outputs(list) = AudioOutputReader.read() {
            outputs = list
        }
    }

    @MainActor
    func loadFromHealthKit() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let result = try await reader.fetchWithCoverage(days: 90)
            if result.samples.isEmpty {
                notice = "未读取到耳机音频暴露记录，可在「更多」导入导出包或体验示例数据。"
            } else {
                apply(samples: result.samples, label: "iPod touch 健康 (近 90 天)")
            }
        } catch {
            notice = "当前环境无法读取 HealthKit，可导入导出包或体验 30 天示例数据。"
        }
    }

    @MainActor
    func importArchive(url: URL) {
        loading = true
        Task.detached(priority: .userInitiated) { [engine] in
            do {
                let export = try HealthExport.read(url)
                try? export.save()
                let res = engine.compute(samples: export.samples, countedGap: 60)
                await MainActor.run {
                    self.computed = res
                    self.sourceLabel = url.lastPathComponent
                    self.loading = false
                    self.notice = "已导入 \(export.samples.count) 条耳机音频记录。"
                }
            } catch {
                await MainActor.run {
                    self.loading = false
                    self.notice = "导入失败：\(error.localizedDescription)"
                }
            }
        }
    }

    @MainActor
    func loadSampleData() {
        let now = Date()
        let cal = Calendar(identifier: .gregorian)
        let todayStart = cal.startOfDay(for: now)
        var rows: [RawSample] = []
        let presets: [(String, String, String, String)] = [
            ("EarPods (3.5 mm)", "Apple Inc.", "3.5mm Wired", "wired-35mm"),
            ("AirPods Pro 2", "Apple Inc.", "A3047", "0x2024"),
            ("Sony WH-1000XM6", "Sony", "WH-1000XM6", "wh-1000xm6"),
        ]
        for day in 0..<30 {
            guard let dayDate = cal.date(byAdding: .day, value: -day, to: todayStart) else { continue }
            for slot in 0..<3 {
                let hour = [9, 14, 20][slot]
                guard let start = cal.date(bySettingHour: hour, minute: 15, second: 0, of: dayDate) else { continue }
                let mins = 30 + ((day * 13 + slot * 19) % 35)
                let end = min(now.addingTimeInterval(-60), start.addingTimeInterval(Double(mins * 60)))
                guard end > start.addingTimeInterval(120) else { continue }
                let dev = presets[(day + slot) % presets.count]
                rows.append(RawSample(
                    start: start.timeIntervalSince1970,
                    end: end.timeIntervalSince1970,
                    db: 65.0 + Double((day + slot * 3) % 14),
                    name: dev.0, mfr: dev.1, model: dev.2, lid: dev.3, sourceName: "iPod touch"
                ))
            }
        }
        apply(samples: rows, label: "30 天经典示例（含 3.5mm 耳机）")
    }

    @MainActor
    private func apply(samples: [RawSample], label: String) {
        computed = engine.compute(samples: samples, countedGap: 60)
        sourceLabel = label
    }
}

private struct TouchRootView: View {
    @StateObject private var store = TouchStore()
    @AppStorage("touch.theme") private var themeRaw = TouchTheme.spaceGray.rawValue
    @AppStorage("touch.dailyGoalMinutes") private var dailyGoal = 240
    @State private var selectedTab = UserDefaults.standard.integer(forKey: "capture.touchTab")
    @State private var showImporter = false
    @State private var showPosterSheet = false

    private var theme: TouchTheme { TouchTheme(rawValue: themeRaw) ?? .spaceGray }

    var body: some View {
        TabView(selection: $selectedTab) {
            TouchOverviewTab(store: store, theme: theme, dailyGoal: dailyGoal, onOpenPoster: { showPosterSheet = true })
                .tabItem { Label { Text(verbatim: L10n.text("概览")) } icon: { Image(systemName: "square.grid.2x2") } }
                .tag(0)

            TouchStatsCatalogTab(store: store, theme: theme)
                .tabItem { Label { Text(verbatim: L10n.text("统计与设备")) } icon: { Image(systemName: "headphones") } }
                .tag(1)

            TouchSettingsTab(
                store: store,
                theme: theme,
                themeRaw: $themeRaw,
                dailyGoal: $dailyGoal,
                onPickFile: { showImporter = true }
            )
            .tabItem { Label { Text(verbatim: L10n.text("更多")) } icon: { Image(systemName: "slider.horizontal.3") } }
            .tag(2)
        }
        .accentColor(theme.accent)
        .preferredColorScheme(theme.isLight ? .light : .dark)
        .environment(\.locale, L10n.locale)
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.zip, .xml, .data]) { result in
            if case let .success(url) = result { store.importArchive(url: url) }
        }
        .sheet(isPresented: $showPosterSheet) {
            if let comp = store.computed {
                TouchPosterSheet(combined: comp.combined, topDevice: comp.devices.first?.displayName ?? "", theme: theme)
            }
        }
        .alert(store.notice ?? "", isPresented: Binding(get: { store.notice != nil }, set: { if !$0 { store.notice = nil } })) {
            Button("好", role: .cancel) {}
        }
        .task { await store.bootstrap() }
    }
}

private struct TouchOverviewTab: View {
    @ObservedObject var store: TouchStore
    let theme: TouchTheme
    let dailyGoal: Int
    let onOpenPoster: () -> Void

    private static let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    private static let shortFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "M/d"; return f
    }()

    private var todaySeconds: Double {
        store.computed?.combined.library.dailyTotals[Self.dayFmt.string(from: Date()), default: 0] ?? 0
    }

    private var last7Days: [(String, Double)] {
        guard let comp = store.computed else { return [] }
        let cal = Calendar(identifier: .gregorian)
        return (0..<7).reversed().compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return (Self.shortFmt.string(from: date), comp.combined.library.dailyTotals[Self.dayFmt.string(from: date), default: 0])
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // 今日时长核心卡片（320pt 窄屏防截断自适应）
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(verbatim: L10n.text("今日聆听"))
                                .font(.caption.weight(.semibold))
                                .foregroundColor(theme.muted)
                            Spacer()
                            Text(verbatim: store.sourceLabel)
                                .font(.caption2)
                                .foregroundColor(theme.muted)
                                .lineLimit(1)
                        }
                        Text(formatTouchHM(todaySeconds))
                            .font(.system(size: 32, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundColor(theme.text)
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)

                        let progress = min(1.0, todaySeconds / Double(max(1, dailyGoal * 60)))
                        ProgressView(value: progress)
                            .tint(theme.accent)
                        HStack {
                            Text("每日目标 \(dailyGoal / 60)h")
                                .font(.caption2)
                                .foregroundColor(theme.muted)
                            Spacer()
                            Text("\(Int((progress * 100).rounded()))%")
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundColor(theme.accent)
                        }
                    }
                    .padding(14)
                    .background(theme.card)
                    .cornerRadius(16)

                    // 3.5mm 有线耳机孔与蓝牙输出实时探测（iPod touch 经典特色）
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label("音频输出（3.5 mm / 蓝牙）", systemImage: "headphones")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(theme.text)
                            Spacer()
                            Button { store.refreshAudioOutputs() } label: {
                                Text(verbatim: L10n.text("刷新"))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundColor(theme.accent)
                            }
                        }
                        if store.outputs.isEmpty {
                            Text("当前使用内置扬声器，插入 3.5mm 有线耳机或蓝牙耳机后点刷新。")
                                .font(.caption2)
                                .foregroundColor(theme.muted)
                        } else {
                            ForEach(store.outputs) { out in
                                HStack(spacing: 8) {
                                    Image(systemName: out.connection.symbol)
                                        .foregroundColor(theme.accent)
                                    Text(out.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundColor(theme.text)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(out.connection.title)
                                        .font(.caption2)
                                        .foregroundColor(theme.muted)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(theme.card)
                    .cornerRadius(16)

                    // 近 7 天轻量 Canvas 柱状趋势（纯 iOS 15 兼容，A10 满帧省电）
                    if !last7Days.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("近 7 天聆听趋势")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(theme.muted)
                            Canvas { ctx, size in
                                let peak = max(1.0, last7Days.map(\.1).max() ?? 1)
                                let step = size.width / CGFloat(last7Days.count)
                                for (idx, item) in last7Days.enumerated() {
                                    let ratio = CGFloat(item.1 / peak)
                                    let barH = max(4, (size.height - 8) * ratio)
                                    let rect = CGRect(x: CGFloat(idx) * step + 5, y: size.height - barH, width: step - 10, height: barH)
                                    ctx.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(theme.accent.opacity(item.1 > 0 ? 0.9 : 0.25)))
                                }
                            }
                            .frame(height: 86)
                            HStack {
                                ForEach(Array(last7Days.enumerated()), id: \.offset) { _, item in
                                    Text(item.0)
                                        .font(.system(size: 10))
                                        .foregroundColor(theme.muted)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }
                        .padding(14)
                        .background(theme.card)
                        .cornerRadius(16)
                    }

                    // 快捷操作栏
                    HStack(spacing: 8) {
                        if store.computed != nil {
                            Button(action: onOpenPoster) {
                                Label { Text(verbatim: L10n.text("分享海报")) } icon: { Image(systemName: "square.and.arrow.up") }
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .background(theme.accent)
                            .foregroundColor(theme.isLight ? .white : .black)
                            .cornerRadius(12)
                        } else {
                            Button { store.loadSampleData() } label: {
                                Label("体验示例报告", systemImage: "sparkles")
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .background(theme.accent)
                            .foregroundColor(theme.isLight ? .white : .black)
                            .cornerRadius(12)
                        }
                    }
                }
                .padding(12)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("PodsStats Touch")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }
}

private struct TouchStatsCatalogTab: View {
    @ObservedObject var store: TouchStore
    let theme: TouchTheme
    @State private var query = ""

    private var matchedCatalog: [HeadphoneCatalog.Product] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return Array(HeadphoneCatalog.products.prefix(24)) }
        return Array(HeadphoneCatalog.search(q).prefix(36))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let comp = store.computed {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("累计统计")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(theme.muted)
                            HStack(spacing: 8) {
                                metricBox("总时长", formatTouchHM(comp.combined.totalSeconds))
                                metricBox("平均音量", String(format: "%.1f dB", comp.combined.avgDb))
                            }
                            HStack(spacing: 8) {
                                metricBox("活跃天数", "\(comp.combined.activeDayCount) 天")
                                metricBox("聆听次数", "\(comp.combined.sessionCount) 次")
                            }
                        }
                        .padding(12)
                        .background(theme.card)
                        .cornerRadius(16)

                        if !comp.devices.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("常用耳机")
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(theme.muted)
                                ForEach(comp.devices.prefix(5)) { dev in
                                    HStack {
                                        Text(dev.displayName)
                                            .font(.caption.weight(.medium))
                                            .foregroundColor(theme.text)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(formatTouchHM(dev.totalSeconds))
                                            .font(.caption.monospacedDigit())
                                            .foregroundColor(theme.accent)
                                    }
                                }
                            }
                            .padding(12)
                            .background(theme.card)
                            .cornerRadius(16)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("1,777 款音频设备目录")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(theme.muted)
                        TextField("搜索品牌或耳机型号…", text: $query)
                            .textFieldStyle(.roundedBorder)
                            .font(.caption)
                        ForEach(matchedCatalog) { item in
                            HStack {
                                Image(systemName: item.symbol)
                                    .foregroundColor(theme.accent)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundColor(theme.text)
                                        .lineLimit(1)
                                    Text("\(item.brand) · \(item.form.title)")
                                        .font(.caption2)
                                        .foregroundColor(theme.muted)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 3)
                        }
                    }
                    .padding(12)
                    .background(theme.card)
                    .cornerRadius(16)
                }
                .padding(12)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("统计与设备")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private func metricBox(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption2).foregroundColor(theme.muted)
            Text(value).font(.subheadline.weight(.bold).monospacedDigit()).foregroundColor(theme.text).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(theme.background.opacity(0.45))
        .cornerRadius(10)
    }
}

private struct TouchSettingsTab: View {
    @ObservedObject var store: TouchStore
    let theme: TouchTheme
    @Binding var themeRaw: String
    @Binding var dailyGoal: Int
    let onPickFile: () -> Void

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("数据来源")) {
                    Button { Task { await store.loadFromHealthKit() } } label: {
                        Label("读取本机 Apple 健康", systemImage: "heart.text.square")
                    }
                    Button(action: onPickFile) {
                        Label("导入健康导出包 (ZIP / XML)", systemImage: "square.and.arrow.down")
                    }
                    Button { store.loadSampleData() } label: {
                        Label("加载 30 天示例数据", systemImage: "sparkles")
                    }
                }
                Section(header: Text("iPod touch 外观与目标")) {
                    Picker("主题风格", selection: $themeRaw) {
                        ForEach(TouchTheme.allCases) { item in
                            Text(item.rawValue).tag(item.rawValue)
                        }
                    }
                    Stepper("每日目标：\(dailyGoal / 60) 小时", value: $dailyGoal, in: 60...720, step: 30)
                }
                Section(header: Text("隐私与设备说明")) {
                    Text("PodsStats Touch 专为 iPod touch（含第 7 代 iOS 15.8）与 4 英寸紧凑屏幕打造：支持 3.5mm 有线与蓝牙耳机路由识别，所有健康数据 100% 仅在设备本地解析，零上传、零追踪、严禁商用。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("更多")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }
}

func formatTouchHM(_ seconds: Double) -> String {
    let total = max(0, Int(seconds.rounded()))
    let h = total / 3600
    let m = (total % 3600) / 60
    return h > 0 ? "\(h) 小时 \(m) 分" : "\(m) 分钟"
}
