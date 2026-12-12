import PhotosUI
import SwiftUI
import UIKit

enum DailySection: String, CaseIterable, Identifiable {
    case overview, timeline, week, devices, places, mood

    var id: Self { self }
    var title: String {
        switch self {
        case .overview: return L10n.text("今日概览")
        case .timeline: return L10n.text("24 小时分布")
        case .week: return L10n.text("近 7 天")
        case .devices: return L10n.text("当日设备")
        case .places: return L10n.text("聆听地图")
        case .mood: return L10n.text("今日心情")
        }
    }

    static func ordered(_ stored: String) -> [Self] {
        let items = stored.split(separator: ",").compactMap { Self(rawValue: String($0)) }
        return items + allCases.filter { !items.contains($0) }
    }
}

struct DailyLayoutView: View {
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""

    var body: some View {
        List {
            ForEach(DailySection.ordered(order)) { section in
                Toggle(section.title, isOn: Binding(
                    get: { !hidden.split(separator: ",").contains(Substring(section.rawValue)) },
                    set: { enabled in
                        var items = Set(hidden.split(separator: ",").map(String.init))
                        if enabled { items.remove(section.rawValue) } else { items.insert(section.rawValue) }
                        hidden = items.sorted().joined(separator: ",")
                    }
                ))
            }
            .onMove { from, to in
                var items = DailySection.ordered(order)
                items.move(fromOffsets: from, toOffset: to)
                order = items.map(\.rawValue).joined(separator: ",")
            }
        }
        .navigationTitle(L10n.text("整理今日概览"))
        .toolbar(.visible, for: .navigationBar)
        .scrollContentBackground(.hidden)
        .background { ListeningTheme.background.ignoresSafeArea() }
        .toolbar { EditButton() }
    }
}

struct DailyTimeline: View {
    let stats: DeviceStats
    var showsSessions = true
    @AppStorage("preferences.timelineStyle") private var style = TimelineStyle.bars
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum TimelineStyle: String, CaseIterable, Identifiable {
        case ring, bars, list
        var id: Self { self }

        var label: String {
            switch self {
            case .ring: return L10n.text("圆图")
            case .bars: return L10n.text("柱图")
            case .list: return L10n.text("列表")
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L10n.text("24 小时分布"), selection: $style) {
                ForEach(TimelineStyle.allCases) { Text($0.label).tag($0) }
            }
            .listeningSegmentedPicker()
            switch style {
            case .ring:
                HourlyRing(hourly: stats.library.hourlyTotals)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(L10n.text("24 小时分布"))
            case .bars:
                HourlyBars(hourly: stats.library.hourlyTotals, height: 66)
            case .list:
                ForEach(stats.library.hourlyTotals.keys.sorted(), id: \.self) { hour in
                    LabeledContent(String(format: "%02d:00", hour), value: Fmt.hm(stats.library.hourlyTotals[hour] ?? 0))
                        .font(.subheadline.monospacedDigit())
                }
                if stats.library.hourlyTotals.isEmpty { Text(L10n.text("暂无数据")).font(.footnote) }
            }
            if showsSessions {
                let sessions = stats.library.dailySessions.values.flatMap { $0 }.sorted { $0.start < $1.start }
                if !sessions.isEmpty { Text(L10n.text("每次佩戴")).font(.headline) }
                ForEach(Array(sessions.enumerated()), id: \.offset) { _, session in
                    ListeningRecord(title: "\(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                    value: Fmt.hm(session.duration), detail: session.deviceName)
                }
            }
        }
        .listeningPanel()
    }
}

struct PersonalRecords: View {
    let stats: DeviceStats

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("个人纪录")).font(.headline)
            if let streak = stats.library.longestStreak {
                ListeningRecord(title: L10n.text("最长连续使用"),
                                value: L10n.format("%lld 天", Int64(streak.days)),
                                detail: "\(Fmt.prettyDay(streak.from)) – \(Fmt.prettyDay(streak.to))")
            }
            if let month = stats.library.bestMonth {
                ListeningRecord(title: L10n.text("单月最高"), value: Fmt.hm(month.seconds),
                                detail: Fmt.prettyMonth(month.month))
            }
        }
        .listeningPanel()
    }
}

struct SourceBreakdown: View {
    let values: [String: Double]

    var body: some View {
        if !values.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.text("来源设备")).font(.headline)
                ForEach(values.sorted { ($0.value, $0.key) > ($1.value, $1.key) }, id: \.key) { source in
                    LabeledContent(source.key, value: Fmt.hm(source.value)).font(.subheadline)
                }
            }
            .listeningPanel()
        }
    }
}

struct AnnualReportView: View {
    let combined: DeviceStats
    let devices: [DeviceStats]
    @EnvironmentObject private var preferences: Preferences
    @State private var year: Int
    @State private var sharing = false
    @State private var rank: Int?
    private let engine = StatsEngine()

    init(combined: DeviceStats, devices: [DeviceStats]) {
        self.combined = combined
        self.devices = devices
        _year = State(initialValue: Calendar.current.component(.year, from: combined.last ?? Date()))
    }

    private var years: [Int] {
        let available = combined.monthly.compactMap { Int($0.month.prefix(4)) }
        return Set(available).sorted(by: >)
    }

    var body: some View {
        let start = engine.calendar.date(from: DateComponents(year: year, month: 1, day: 1))!
        let end = engine.calendar.date(byAdding: .year, value: 1, to: start)!
        let range = start..<end
        let report = engine.report(for: combined, in: range)
        let top = devices.map { ($0, engine.seconds(for: $0, in: range)) }
            .filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
        ListeningPage {
            Picker(L10n.text("年份"), selection: $year) {
                ForEach(years, id: \.self) { Text(String($0)).tag($0) }
            }
            .pickerStyle(.menu)
            ListeningSummary(title: L10n.text("全年聆听"), seconds: report.totalSeconds, detail: nil)
            ListeningMetrics(values: [
                (L10n.text("活跃天数"), "\(report.activeDayCount)"),
                (L10n.text("佩戴次数"), "\(report.sessionCount)")
            ])
            .listeningPanel()
            if let rank {
                LabeledContent(L10n.text("当年排行榜名次"), value: "#\(rank)")
                    .listeningPanel()
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(L10n.text("每月时长")).font(.headline)
                let monthly = Dictionary(uniqueKeysWithValues: report.monthly.map { ($0.month, $0.seconds) })
                ListeningBars(data: (1...12).map { month in
                    (String(month), monthly[String(format: "%04d-%02d", year, month), default: 0])
                }, height: 75)
            }
            .listeningPanel()
            if !top.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.text("年度常用耳机")).font(.headline)
                    ForEach(top.prefix(5), id: \.0.id) { device, seconds in
                        LabeledContent(preferences.name(for: device), value: Fmt.hm(seconds))
                            .font(.subheadline)
                    }
                }
                .listeningPanel()
            }
            SourceBreakdown(values: report.library.sourceTotals)
        }
        .navigationTitle(L10n.text("年度报告"))
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { sharing = true } label: { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel(L10n.text("分享报告"))
            }
        }
        .sheet(isPresented: $sharing) {
            ShareReportView(report: report, title: top.first.map { preferences.name(for: $0.0) } ?? String(year),
                            lifetime: report, heading: "年度报告")
        }
        .task(id: year) {
            rank = nil
            do {
                let value = try await LeaderboardSync.annualRank(year: year)
                if !Task.isCancelled { rank = value }
            } catch {
                if !Task.isCancelled { print("Annual rank: \(error.localizedDescription)") }
            }
        }
    }
}

struct ProfileEditor: View {
    @AppStorage("preferences.nickname") private var nickname = ""
    @AppStorage("preferences.avatar") private var avatar = Data()
    @State private var selection: PhotosPickerItem?
    @State private var photoError = false

    var body: some View {
        HStack(spacing: 14) {
            PhotosPicker(selection: $selection, matching: .images) {
                Group {
                    if let image = UIImage(data: avatar) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable().scaledToFit().foregroundStyle(ListeningTheme.accent)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(Circle())
            }
            .accessibilityLabel(L10n.text("更换头像"))
            VStack(alignment: .leading, spacing: 5) {
                TextField(L10n.text("昵称"), text: $nickname)
                    .font(.headline)
                    .listeningFrostInput(cornerRadius: 12)
                    .onChange(of: nickname) { value in
                        if value.count > 24 { nickname = String(value.prefix(24)) }
                    }
                if !avatar.isEmpty {
                    Button(L10n.text("恢复默认头像")) { avatar = Data(); selection = nil }
                        .font(.caption)
                }
            }
        }
        .listeningPanel()
        .task(id: selection) {
            guard let selection else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self),
                      let image = UIImage(data: data), !Task.isCancelled else { return }
                let output = UIGraphicsImageRenderer(size: CGSize(width: 192, height: 192)).image { _ in
                    let scale = max(192 / image.size.width, 192 / image.size.height)
                    let width = image.size.width * scale
                    let height = image.size.height * scale
                    image.draw(in: CGRect(x: (192 - width) / 2, y: (192 - height) / 2, width: width, height: height))
                }
                if let data = output.jpegData(compressionQuality: 0.84) { avatar = data }
            } catch {
                if !Task.isCancelled { photoError = true }
            }
        }
        .alert(L10n.text("无法读取图片"), isPresented: $photoError) { Button(L10n.text("关闭")) {} }
    }
}
