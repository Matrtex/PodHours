// 年度聆听总结多页回顾视图。

import SwiftUI

struct AnnualReportView: View {
    let combined: DeviceStats
    let devices: [DeviceStats]
    let revision: UUID?
    @State private var summary: AnnualSummary?

    private struct Request: Equatable {
        let year: Int
        let revision: UUID?
    }

    private struct AnnualSummary {
        let request: Request
        let report: DeviceStats
        let top: [(DeviceStats, Double)]
    }
    @EnvironmentObject private var preferences: Preferences
    @State private var year: Int
    @State private var sharing = false
    @State private var rank: Int?
    private let engine = StatsEngine()

    init(combined: DeviceStats, devices: [DeviceStats], revision: UUID?) {
        self.revision = revision
        self.combined = combined
        self.devices = devices
        _year = State(initialValue: Int(combined.monthly.last?.month.prefix(4) ?? "") ?? StatsEngine().calendar.component(.year, from: Date()))
    }

    private var years: [Int] {
        let available = combined.monthly.compactMap { Int($0.month.prefix(4)) }
        return Set(available).sorted(by: >)
    }

    var body: some View {
        let request = Request(year: year, revision: revision)
        let current = summary?.request == request ? summary : nil
        ListeningPage {
            if !years.isEmpty {
                ListeningGlassMenuPicker(
                    title: L10n.text("年份"),
                    selection: $year,
                    options: years
                ) { String($0) }
                .listeningPanel(padding: 14, cornerRadius: 18)
            }
            if let current {
                details(report: current.report, top: current.top)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .navigationTitle(L10n.text("年度报告"))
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
                ShareReportView(report: current.report, title: current.top.first.map { preferences.name(for: $0.0) } ?? String(year),
                                lifetime: current.report, heading: "年度报告")
            }
        }
        .task(id: request) { await calculate(request) }
        .onChange(of: years) { values in
            if let latest = values.first, !values.contains(year) { year = latest }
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

    // 只在年份或底层数据改变时计算，加载榜单和打开分享页复用当前结果。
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

    @ViewBuilder
    private func details(report: DeviceStats, top: [(DeviceStats, Double)]) -> some View {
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
            Text(L10n.text("每月时长"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            let monthly = Dictionary(uniqueKeysWithValues: report.monthly.map { ($0.month, $0.seconds) })
            ListeningBars(data: (1...12).map { month in
                (String(month), monthly[String(format: "%04d-%02d", year, month), default: 0])
            }, height: 75)
        }
        .listeningPanel()
        if !top.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.text("年度常用耳机"))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(top, id: \.0.id) { device, seconds in
                    LabeledContent(preferences.name(for: device), value: Fmt.hm(seconds))
                        .font(.subheadline)
                        .accessibilityElement(children: .combine)
                }
            }
            .listeningPanel()
        }
        SourceBreakdown(values: report.library.sourceTotals)
    }
}
