// 统计页年度热力图卡片：按年份展示 365 天颜色深浅贡献格，支持年份切换与单日点选。

import SwiftUI

struct AnnualHeatmapCard: View {
    let lifetime: DeviceStats
    let anchor: Date
    let engine: StatsEngine
    let onSelectDay: (Date) -> Void

    @State private var selectedYear: Int
    @State private var focusedDayKey: String?
    @State private var yearCache: YearHeatmapSnapshot?

    init(lifetime: DeviceStats, anchor: Date, engine: StatsEngine, onSelectDay: @escaping (Date) -> Void) {
        self.lifetime = lifetime
        self.anchor = anchor
        self.engine = engine
        self.onSelectDay = onSelectDay
        let defaultYear = engine.calendar.component(.year, from: anchor)
        _selectedYear = State(initialValue: defaultYear)
    }

    private var availableYears: [Int] {
        var set = Set(lifetime.monthly.compactMap { Int($0.month.prefix(4)) })
        set.insert(engine.calendar.component(.year, from: anchor))
        return set.sorted(by: >)
    }

    private struct GridCell: Identifiable {
        let id: String
        let date: Date?
        let dayKey: String?
        let seconds: Double
    }

    private struct YearHeatmapSnapshot {
        let cacheKey: String
        let weeks: [[GridCell]]
        let yearTotal: Double
        let activeDays: Int
        let maxDaySeconds: Double
    }

    private func computeSnapshot(for year: Int, cacheKey: String) -> YearHeatmapSnapshot {
        let weeks = buildWeeks(for: year)
        let dailyMap = lifetime.library.dailyTotals
        let yearPrefix = "\(year)-"
        var yearTotal: Double = 0
        var activeDays = 0
        var maxDaySeconds: Double = 1800
        for (key, value) in dailyMap where key.hasPrefix(yearPrefix) {
            yearTotal += value
            if value > 0 { activeDays += 1 }
            if value > maxDaySeconds { maxDaySeconds = value }
        }
        if activeDays == 0 { maxDaySeconds = 3600 }
        return YearHeatmapSnapshot(
            cacheKey: cacheKey,
            weeks: weeks,
            yearTotal: yearTotal,
            activeDays: activeDays,
            maxDaySeconds: maxDaySeconds
        )
    }

    var body: some View {
        let cal = engine.calendar
        let year = availableYears.contains(selectedYear) ? selectedYear : (availableYears.first ?? cal.component(.year, from: anchor))
        let cacheKey = "\(year)|\(lifetime.library.dailyTotals.count)|\(Int(lifetime.totalSeconds))"
        let snapshot = (yearCache?.cacheKey == cacheKey ? yearCache : nil) ?? computeSnapshot(for: year, cacheKey: cacheKey)
        let weeks = snapshot.weeks
        let dailyMap = lifetime.library.dailyTotals
        let cellSize: CGFloat = 11
        let gap: CGFloat = 3
        let step = cellSize + gap
        let canvasWidth = max(1, CGFloat(weeks.count) * step - gap)
        let canvasHeight = 7 * step - gap

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Label(L10n.text("年度热力图"), systemImage: "square.grid.3x3.fill")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.mint)
                Spacer()
                if availableYears.count > 1 {
                    Menu {
                        ForEach(availableYears, id: \.self) { candidate in
                            Button {
                                selectedYear = candidate
                                focusedDayKey = nil
                            } label: {
                                if candidate == year {
                                    Label(String(candidate), systemImage: "checkmark")
                                } else {
                                    Text(String(candidate))
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(String(year)).monospacedDigit()
                            Image(systemName: "chevron.up.chevron.down").font(.caption2)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.mint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .listeningGlassControl(tint: ListeningTheme.mint, selected: true, interactive: true)
                    }
                } else {
                    Text(String(year))
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }

            HStack(spacing: 12) {
                Text(L10n.format("全年累计 %@", Fmt.hm(snapshot.yearTotal)))
                Text("·")
                Text(L10n.format("活跃 %lld 天", Int64(snapshot.activeDays)))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(ListeningTheme.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                // 使用单个 Canvas 合批绘制 5 档强度格子，将约 371 个独立视图节点压缩为 1 个渲染节点。
                Canvas { graphics, _ in
                    var buckets = Array(repeating: Path(), count: 5)
                    var focusedRect: CGRect?
                    for (colIdx, week) in weeks.enumerated() {
                        let x = CGFloat(colIdx) * step
                        for (rowIdx, cell) in week.enumerated() {
                            guard let key = cell.dayKey else { continue }
                            let y = CGFloat(rowIdx) * step
                            let rect = CGRect(x: x, y: y, width: cellSize, height: cellSize)
                            let level = intensityLevel(seconds: cell.seconds, peak: snapshot.maxDaySeconds)
                            buckets[level].addRoundedRect(in: rect, cornerSize: CGSize(width: 2.5, height: 2.5))
                            if focusedDayKey == key {
                                focusedRect = rect
                            }
                        }
                    }
                    for level in 0..<5 where !buckets[level].isEmpty {
                        graphics.fill(buckets[level], with: .color(cellColor(level: level)))
                    }
                    if let focusedRect {
                        let focusPath = Path(roundedRect: focusedRect.insetBy(dx: 0.6, dy: 0.6), cornerRadius: 2.5)
                        graphics.stroke(focusPath, with: .color(ListeningTheme.text), lineWidth: 1.2)
                    }
                }
                .frame(width: canvasWidth, height: canvasHeight)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
                .gesture(SpatialTapGesture().onEnded { value in
                    let col = Int(value.location.x / step)
                    let row = Int(value.location.y / step)
                    guard col >= 0, col < weeks.count, row >= 0, row < weeks[col].count,
                          let key = weeks[col][row].dayKey else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    focusedDayKey = key
                })
                .accessibilityLabel(L10n.text("年度热力图"))
            }
            .onAppear {
                if yearCache?.cacheKey != cacheKey {
                    yearCache = snapshot
                }
            }
            .onChange(of: cacheKey) { nextKey in
                if yearCache?.cacheKey != nextKey {
                    yearCache = computeSnapshot(for: year, cacheKey: nextKey)
                }
            }

            HStack(spacing: 6) {
                Text(L10n.text("少")).font(.caption2).foregroundStyle(ListeningTheme.secondary)
                ForEach(0..<5, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(cellColor(level: level))
                        .frame(width: 10, height: 10)
                }
                Text(L10n.text("多")).font(.caption2).foregroundStyle(ListeningTheme.secondary)
                Spacer()
                if let key = focusedDayKey, let date = engine.dayDate(key) {
                    let sec = dailyMap[key, default: 0]
                    Button {
                        if sec > 0 { onSelectDay(date) }
                    } label: {
                        Text("\(Fmt.prettyDay(key)) · \(Fmt.hm(sec))")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.mint)
                    }
                    .disabled(sec <= 0)
                }
            }
        }
        .listeningPanel()
    }

    private func buildWeeks(for year: Int) -> [[GridCell]] {
        let cal = engine.calendar
        guard let jan1 = cal.date(from: DateComponents(year: year, month: 1, day: 1)),
              let nextJan1 = cal.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else {
            return []
        }
        // 以周一为每列第 0 行，与常见贡献热力图对齐。
        let firstWeekday = (cal.component(.weekday, from: jan1) + 5) % 7
        var weeks: [[GridCell]] = []
        var column: [GridCell] = (0..<firstWeekday).map { idx in
            GridCell(id: "pad-start-\(idx)", date: nil, dayKey: nil, seconds: 0)
        }
        var cursor = jan1
        while cursor < nextJan1 {
            let key = engine.dayKey(cursor)
            let sec = lifetime.library.dailyTotals[key, default: 0]
            column.append(GridCell(id: key, date: cursor, dayKey: key, seconds: sec))
            if column.count == 7 {
                weeks.append(column)
                column = []
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        if !column.isEmpty {
            while column.count < 7 {
                column.append(GridCell(id: "pad-end-\(column.count)", date: nil, dayKey: nil, seconds: 0))
            }
            weeks.append(column)
        }
        return weeks
    }

    private func intensityLevel(seconds: Double, peak: Double) -> Int {
        guard seconds > 0 else { return 0 }
        let ratio = seconds / peak
        if ratio < 0.20 { return 1 }
        if ratio < 0.45 { return 2 }
        if ratio < 0.72 { return 3 }
        return 4
    }

    private func cellColor(level: Int) -> Color {
        switch level {
        case 0: return ListeningTheme.border.opacity(0.24)
        case 1: return ListeningTheme.mint.opacity(0.28)
        case 2: return ListeningTheme.mint.opacity(0.52)
        case 3: return ListeningTheme.mint.opacity(0.78)
        default: return ListeningTheme.mint
        }
    }
}
