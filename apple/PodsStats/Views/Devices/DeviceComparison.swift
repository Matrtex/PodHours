// 多副耳机佩戴时长、音量与习惯并排对比视图。

import SwiftUI

struct DeviceComparisonView: View {
    let devices: [DeviceStats]
    let anchor: Date
    let revision: UUID?

    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var firstID: String
    @State private var secondID: String
    @State private var period: ReportPeriod = .month
    @State private var comparison: Comparison?

    init(devices: [DeviceStats], anchor: Date, revision: UUID?) {
        self.devices = devices
        self.anchor = anchor
        self.revision = revision
        _firstID = State(initialValue: devices.first?.id ?? "")
        _secondID = State(initialValue: devices.dropFirst().first?.id ?? "")
    }

    private struct Request: Equatable {
        let first: String
        let second: String
        let range: Range<Date>?
        let revision: UUID?
    }

    private struct Comparison {
        let request: Request
        let first: DeviceStats
        let second: DeviceStats
    }

    var body: some View {
        let first = devices.first { $0.id == firstID }
        let second = devices.first { $0.id == secondID }
        let request = Request(first: firstID, second: secondID, range: range, revision: revision)
        ListeningPage {
            VStack(alignment: .leading, spacing: 0) {
                let firstOptions = devices.filter { $0.id != secondID }
                let secondOptions = devices.filter { $0.id != firstID }
                if !firstOptions.isEmpty {
                    ListeningGlassMenuPicker(
                        title: L10n.text("耳机一"),
                        selection: $firstID,
                        options: firstOptions.map(\.id)
                    ) { id in
                        firstOptions.first { $0.id == id }.map { preferences.name(for: $0) } ?? id
                    }
                    ListeningSettingsDivider()
                }
                if !secondOptions.isEmpty {
                    ListeningGlassMenuPicker(
                        title: L10n.text("耳机二"),
                        selection: $secondID,
                        options: secondOptions.map(\.id)
                    ) { id in
                        secondOptions.first { $0.id == id }.map { preferences.name(for: $0) } ?? id
                    }
                    ListeningSettingsDivider()
                }
                if !firstOptions.isEmpty && !secondOptions.isEmpty {
                    ListeningSettingsDivider()
                    Button {
                        let tmp = firstID
                        firstID = secondID
                        secondID = tmp
                    } label: {
                        Label(L10n.text("⇄ 对调两副耳机"), systemImage: "arrow.left.arrow.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ListeningTheme.accent)
                }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("日期范围"),
                    selection: $period,
                    options: [ReportPeriod.week, .month, .quarter, .year, .all]
                ) { $0.title }
                if let range {
                    Text("\(Fmt.date(range.lowerBound)) – \(Fmt.date(range.upperBound.addingTimeInterval(-1)))")
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.top, 2)
                }
            }
            .listeningPanel()
            if first == nil || second == nil || firstID == secondID {
                ListeningEmptyState(title: L10n.text("请选择两副耳机"))
            } else if let comparison, comparison.request == request {
                results(comparison)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 100)
            }
        }
        .navigationTitle(L10n.text("对比耳机"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task(id: request) {
            guard let first, let second, firstID != secondID else { return }
            await load(first, second, request: request)
        }
        .onChange(of: devices.map(\.id)) { ids in
            let first = ids.contains(firstID) ? firstID : (ids.first { $0 != secondID } ?? "")
            firstID = first
            if secondID == first || !ids.contains(secondID) {
                secondID = ids.first { $0 != first } ?? ""
            }
        }
    }

    private var range: Range<Date>? {
        guard let days = period.days else { return nil }
        let calendar = StatsEngine().calendar
        guard let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: anchor)),
              let start = calendar.date(byAdding: .day, value: -days, to: end) else { return nil }
        return start..<end
    }

    @MainActor
    private func load(_ first: DeviceStats, _ second: DeviceStats, request: Request) async {
        guard let range = request.range else {
            comparison = Comparison(request: request, first: first, second: second)
            return
        }
        // 两副耳机复用报告引擎的同一个日期区间和本机统计口径。
        let reports = await Task.detached(priority: .userInitiated) {
            let engine = StatsEngine()
            return (engine.report(for: first, in: range), engine.report(for: second, in: range))
        }.value
        guard !Task.isCancelled else { return }
        comparison = Comparison(request: request, first: reports.0, second: reports.1)
    }

    private struct PKMetric: Identifiable {
        let id: String
        let label: String
        let aVal: Double
        let bVal: Double
        let aHas: Bool
        let bHas: Bool
        let aText: String
        let bText: String
        let preferHigher: Bool
    }

    private func nightSharePercent(_ device: DeviceStats) -> Double {
        guard device.totalSeconds > 0 else { return 0 }
        let night = [22, 23, 0, 1, 2, 3, 4, 5].reduce(0.0) { $0 + device.library.hourlyTotals[$1, default: 0] }
        return night / device.totalSeconds * 100.0
    }

    private func results(_ comparison: Comparison) -> some View {
        let a = comparison.first
        let b = comparison.second
        let aName = preferences.name(for: a)
        let bName = preferences.name(for: b)
        let aNight = nightSharePercent(a)
        let bNight = nightSharePercent(b)

        let rows: [PKMetric] = [
            PKMetric(id: "total", label: "累计时长", aVal: a.totalSeconds, bVal: b.totalSeconds,
                     aHas: a.totalSeconds > 0, bHas: b.totalSeconds > 0,
                     aText: Fmt.hm(a.totalSeconds), bText: Fmt.hm(b.totalSeconds), preferHigher: true),
            PKMetric(id: "db", label: "平均音量", aVal: a.avgDb, bVal: b.avgDb,
                     aHas: a.measuredSeconds > 0, bHas: b.measuredSeconds > 0,
                     aText: a.measuredSeconds > 0 ? String(format: "%.1f dB", a.avgDb) : "—",
                     bText: b.measuredSeconds > 0 ? String(format: "%.1f dB", b.avgDb) : "—", preferHigher: false),
            PKMetric(id: "ge80", label: "高音量占比（≥80 dB）", aVal: a.ge80Percent, bVal: b.ge80Percent,
                     aHas: a.measuredSeconds > 0, bHas: b.measuredSeconds > 0,
                     aText: a.measuredSeconds > 0 ? String(format: "%.1f%%", a.ge80Percent) : "—",
                     bText: b.measuredSeconds > 0 ? String(format: "%.1f%%", b.ge80Percent) : "—", preferHigher: false),
            PKMetric(id: "days", label: "活跃天数", aVal: Double(a.activeDayCount), bVal: Double(b.activeDayCount),
                     aHas: a.activeDayCount > 0, bHas: b.activeDayCount > 0,
                     aText: L10n.format("%lld 天", Int64(a.activeDayCount)),
                     bText: L10n.format("%lld 天", Int64(b.activeDayCount)), preferHigher: true),
            PKMetric(id: "longest", label: "单次最长", aVal: a.longestSession, bVal: b.longestSession,
                     aHas: a.longestSession > 0, bHas: b.longestSession > 0,
                     aText: Fmt.hm(a.longestSession), bText: Fmt.hm(b.longestSession), preferHigher: true),
            PKMetric(id: "night", label: "深夜偏好", aVal: aNight, bVal: bNight,
                     aHas: a.totalSeconds > 0, bHas: b.totalSeconds > 0,
                     aText: String(format: "%.0f%%", aNight), bText: String(format: "%.0f%%", bNight), preferHigher: true),
        ]

        let mainWinner = a.totalSeconds >= b.totalSeconds ? aName : bName
        let safeWinner: String? = (a.measuredSeconds > 0 && b.measuredSeconds > 0)
            ? (a.avgDb <= b.avgDb ? aName : bName)
            : nil
        let verdict = (safeWinner != nil && safeWinner != mainWinner)
            ? L10n.format("主力担当：%@ · 护耳优等生：%@", mainWinner, safeWinner!)
            : L10n.format("综合主力优胜：%@", mainWinner)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(aName).font(.subheadline.weight(.bold)).foregroundStyle(ListeningTheme.mint).lineLimit(1)
                Spacer()
                Text("VS").font(.caption.weight(.heavy)).foregroundStyle(ListeningTheme.secondary)
                Spacer()
                Text(bName).font(.subheadline.weight(.bold)).foregroundStyle(ListeningTheme.blue).lineLimit(1)
            }

            ForEach(rows) { row in
                let maxVal = max(row.aVal, row.bVal, 0.001)
                let both = row.aHas && row.bHas
                let leftWin = both && (row.preferHigher ? row.aVal > row.bVal : row.aVal < row.bVal)
                let rightWin = both && (row.preferHigher ? row.bVal > row.aVal : row.bVal < row.aVal)
                VStack(spacing: 5) {
                    HStack {
                        Text(row.aText)
                            .font(.caption.weight(leftWin ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(leftWin ? ListeningTheme.mint : ListeningTheme.text)
                        Spacer()
                        Text(L10n.text(row.label))
                            .font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary)
                        Spacer()
                        Text(row.bText)
                            .font(.caption.weight(rightWin ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(rightWin ? ListeningTheme.blue : ListeningTheme.text)
                    }
                    HStack(spacing: 6) {
                        ProgressView(value: row.aHas ? max(0.05, row.aVal / maxVal) : 0)
                            .tint(ListeningTheme.mint)
                        ProgressView(value: row.bHas ? max(0.05, row.bVal / maxVal) : 0)
                            .tint(ListeningTheme.blue)
                    }
                }
            }

            Text("✦ \(verdict)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(ListeningTheme.accent)
                .padding(.top, 4)
        }
        .listeningPanel()
    }
}
