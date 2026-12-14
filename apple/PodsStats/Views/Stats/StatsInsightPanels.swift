import SwiftUI

// 统计页 24 小时点阵时钟与星期节奏卡片
struct StatsRhythmPanel: View {
    let library: LibraryStats
    let engine: StatsEngine

    private var localizedCalendar: Calendar {
        var calendar = engine.calendar
        calendar.locale = L10n.locale
        return calendar
    }

    var body: some View {
        let busiest = ListeningPersona.busiestPart(library.hourlyTotals)
        let peakHour = library.hourlyTotals.max { $0.value < $1.value }?.key
        VStack(alignment: .leading, spacing: 14) {
            Label(L10n.text("24 小时点阵时钟与节奏"), systemImage: "waveform")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.blue)

            HStack(spacing: 14) {
                StarHaloRing(
                    tint: ListeningTheme.blue,
                    highlight: ListeningTheme.mint,
                    hourly: library.hourlyTotals,
                    animated: false,
                    size: 158
                )
                VStack(alignment: .leading, spacing: 8) {
                    if let peakHour {
                        Text(L10n.text("这个时段使用最多"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                        Text(String(format: "%02d:00–%02d:00", peakHour, (peakHour + 1) % 24))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(ListeningTheme.accent)
                    }
                    if let busiest {
                        HStack {
                            Text(L10n.text(busiest.label))
                            Spacer()
                            Text(busiest.share, format: .percent.precision(.fractionLength(0)))
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.mint)
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(ListeningTheme.mint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HourlyBars(hourly: library.hourlyTotals, height: 48)
            let parts = ListeningPersona.parts(library.hourlyTotals)
            if !parts.isEmpty {
                ListeningMetrics(values: parts.map { part in
                    (L10n.text(part.label), part.share.formatted(.percent.precision(.fractionLength(0))))
                })
            }
            Divider()
            Text(L10n.text("按星期汇总")).font(.subheadline.weight(.semibold))
            let weekday = localizedCalendar.shortStandaloneWeekdaySymbols
            let days = [2, 3, 4, 5, 6, 7, 1].map { (weekday[$0 - 1], library.weekdayTotals[$0, default: 0]) }
            ListeningBars(data: days, height: 48)
        }
        .listeningPanel()
    }
}

// 统计页聆听时光机与 WHO 护耳参考卡片
struct StatsTimeMachineWhoPanel: View {
    let current: DeviceStats
    let anchor: Date
    let engine: StatsEngine

    var body: some View {
        let totalHours = current.totalSeconds / 3600.0
        let albums = max(1, Int((current.totalSeconds / 60.0 / 45.0).rounded()))
        let flights = totalHours / 14.0
        let avgDb = current.avgDb > 0 ? current.avgDb : 65.0
        // WHO 参考标准：80 dB 每周推荐上限 40 小时，每升高 3 dB 上限减半
        let weeklyBudgetHours = 40.0 * pow(2.0, (80.0 - avgDb) / 3.0)
        let spanStart = min(current.first ?? anchor, anchor)
        let spanEnd = max(anchor, spanStart.addingTimeInterval(86400))
        let last = engine.calendar.startOfDay(for: spanEnd.addingTimeInterval(-0.001))
        let spanDays = max(1, (engine.calendar.dateComponents([.day], from: spanStart, to: last).day ?? 0) + 1)
        let weeklyActualHours = totalHours / max(1.0, Double(spanDays) / 7.0)
        let whoUsage = min(1.0, weeklyActualHours / max(0.5, weeklyBudgetHours))

        VStack(alignment: .leading, spacing: 14) {
            Label(L10n.text("聆听时光机 & WHO 护耳参考"), systemImage: "sparkles")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.accent)

            ListeningMetrics(values: [
                (L10n.text("黑胶专辑折算"), L10n.format("%lld 张", Int64(albums))),
                (L10n.text("跨洋航程折算"), String(format: "%.1f 趟", flights)),
                (L10n.text("WHO 推荐周上限"), weeklyBudgetHours >= 168 ? L10n.text("低风险") : String(format: "%.1f h/周", weeklyBudgetHours)),
            ])

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("基于 WHO 模型的平均暴露负荷"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                    Spacer()
                    Text(whoUsage, format: .percent.precision(.fractionLength(0)))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(whoUsage >= 0.85 ? ListeningTheme.rose : ListeningTheme.mint)
                }
                Canvas { graphics, size in
                    let track = CGRect(origin: .zero, size: size)
                    graphics.fill(Path(roundedRect: track, cornerRadius: size.height * 0.5),
                                  with: .color(ListeningTheme.border.opacity(0.25)))
                    let fillW = max(8, size.width * CGFloat(whoUsage))
                    let fillRect = CGRect(x: 0, y: 0, width: min(size.width, fillW), height: size.height)
                    graphics.fill(Path(roundedRect: fillRect, cornerRadius: size.height * 0.5),
                                  with: .color(whoUsage >= 0.85 ? ListeningTheme.rose : ListeningTheme.mint))
                }
                .frame(height: 6)
            }
        }
        .listeningPanel()
    }
}

// 统计页音量分布与阈值占比卡片
struct StatsVolumePanel: View {
    let current: DeviceStats
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label(L10n.text("音量分布"), systemImage: "speaker.wave.2")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.amber)
            VolumeBadge(avgDb: current.avgDb)
            VolumeScale(db: current.avgDb)
            Text(String(format: "%.0f%% ≥ 80 dB", current.ge80Percent))
                .font(.caption).foregroundStyle(ListeningTheme.secondary)
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 11) {
                ForEach(Array(current.library.volumeBuckets.enumerated()), id: \.offset) { index, bucket in
                    let share = current.measuredSeconds > 0 ? bucket.seconds / current.measuredSeconds : 0
                    let progress = ProgressView(value: share)
                        .tint(index >= 3 ? ListeningTheme.rose : ListeningTheme.mint)
                        .accessibilityHidden(true)
                    GridRow {
                        Text(bucket.label)
                        if !typeSize.isAccessibilitySize { progress }
                        Text(share, format: .percent.precision(.fractionLength(0)))
                            .gridCellAnchor(.trailing)
                    }
                    .accessibilityElement(children: .combine)
                    if typeSize.isAccessibilitySize { progress }
                }
            }
            .font(.caption.monospacedDigit())
        }
        .listeningPanel()
    }
}

// 统计页本期纪录卡片
struct StatsRecordsPanel: View {
    let current: DeviceStats

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L10n.text("本期纪录"), systemImage: "trophy")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.rose)
            if let day = current.library.longestDay {
                ListeningRecord(title: L10n.text("单日最长"), value: Fmt.hm(day.seconds), detail: Fmt.prettyDay(day.day))
            }
            if let streak = current.library.longestStreak {
                ListeningRecord(title: L10n.text("最长连续使用"), value: "\(streak.days) " + L10n.text("天"),
                                detail: "\(Fmt.prettyDay(streak.from)) – \(Fmt.prettyDay(streak.to))")
            }
            if let month = current.library.bestMonth {
                ListeningRecord(title: L10n.text("单月最高"), value: Fmt.hm(month.seconds), detail: Fmt.prettyMonth(month.month))
            }
        }
        .listeningPanel()
    }
}
