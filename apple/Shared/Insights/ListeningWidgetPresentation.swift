// 桌面与表盘小组件统一视觉样式与排版辅助。

import SwiftUI
import WidgetKit
#if canImport(UIKit)
import UIKit
#endif

enum WidgetMetric: String, CaseIterable {
    case today, week, total, hours, timelineRing, timelineBars, timelineList, monthOverview, featuredDevice, avgVolume

    static let iosPreviewCases: [WidgetMetric] = [
        .today, .week, .total, .hours, .timelineRing, .timelineBars, .timelineList, .monthOverview, .featuredDevice
    ]

    func title(language: String) -> String {
        let text = ListeningWidgetCopy(language: language)
        switch self {
        case .today: return text.today
        case .week: return text.week
        case .total: return text.total
        case .hours: return text.hours
        case .timelineRing: return text.timelineRing
        case .timelineBars: return text.timelineBars
        case .timelineList: return text.timelineList
        case .monthOverview: return text.monthOverview
        case .featuredDevice: return text.featuredDevice
        case .avgVolume: return text.avgVolume
        }
    }
}

struct ListeningWidgetPresentation: View {
    let summary: ListeningSnapshot?
    let date: Date
    let metric: WidgetMetric
    let family: WidgetFamily
    var language: String? = nil
    var isChristmas: Bool = false

    private var dayOffset: Int {
        guard let day = summary?.day else { return 0 }
        let calendar = Calendar.current
        let from = calendar.startOfDay(for: day)
        let through = calendar.startOfDay(for: date)
        return max(0, calendar.dateComponents([.day], from: from, to: through).day ?? 0)
    }

    private var days: [Double] {
        guard let summary, !summary.dailySeconds.isEmpty else { return [] }
        #if os(watchOS)
        guard summary.includesToday(date) else { return [] }
        #endif
        let offset = min(7, dayOffset)
        return Array(summary.dailySeconds.dropFirst(offset)) + Array(repeating: 0, count: offset)
    }

    private var duration: Double? {
        guard let summary else { return nil }
        #if os(watchOS)
        guard summary.includesToday(date) || metric == .total || metric == .avgVolume || metric == .featuredDevice else { return nil }
        #endif
        switch metric {
        case .today, .hours, .timelineRing, .timelineBars, .timelineList:
            return summary.includesToday(date) ? summary.todaySeconds : 0
        case .week:
            let recent = days
            return recent.isEmpty ? nil : recent.reduce(0, +)
        case .total: return summary.totalSeconds
        case .monthOverview: return summary.monthSeconds ?? 0
        case .featuredDevice:
            let list = summary.headphones ?? []
            let localPreferred = ListeningSnapshot.loadFeaturedHeadphoneID()
            let preferredID = !localPreferred.isEmpty ? localPreferred : (summary.featuredHeadphoneID ?? "")
            let dev = (!preferredID.isEmpty ? list.first { $0.id == preferredID } : nil)
                ?? list.max { $0.totalSeconds < $1.totalSeconds }
            return dev?.totalSeconds ?? 0
        case .avgVolume: return summary.avgDb
        }
    }

    private var series: [Double] {
        switch metric {
        case .today, .week, .total: return days
        case .hours, .timelineRing, .timelineBars, .timelineList:
            return summary?.includesToday(date) == true ? summary?.hourlySeconds ?? [] : []
        case .monthOverview:
            return summary?.monthDailySeconds ?? []
        case .featuredDevice:
            return days
        case .avgVolume:
            return summary?.dailyAvgDb ?? []
        }
    }

    private var languageCode: String {
        L10n.resolvedLanguage(language ?? summary?.language ?? L10n.language)
    }

    private var title: String { metric.title(language: languageCode) }

    var body: some View {
        content.privacySensitive()
            .environment(\.locale, Locale(identifier: languageCode))
            .environment(\.layoutDirection, L10n.isRightToLeft(languageCode) ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder private var content: some View {
        let accent: Color = isChristmas ? Color(red: 0.97, green: 0.79, blue: 0.43) : .teal
        if family == .accessoryInline {
            Label("\(title) \(primaryValueText)", systemImage: metricSymbol)
        } else if family == .accessoryCircular {
            circularAccessory
        } else if family == .accessoryRectangular {
            rectangularAccessory
        } else {
            #if os(watchOS)
            if family == .accessoryCorner {
                cornerAccessory
            } else {
                standardCardContent(accent: accent)
            }
            #else
            standardCardContent(accent: accent)
            #endif
        }
    }

    @ViewBuilder private func standardCardContent(accent: Color) -> some View {
        switch metric {
        case .timelineRing:
            WidgetTimelineRingContent(title: title, durationText: durationText, hourly: series, family: family, accent: accent)
        case .timelineList:
            WidgetTimelineListContent(title: title, durationText: durationText, hourly: series, accent: accent,
                                      emptyText: L10n.text("暂无时段记录", language: languageCode))
        case .monthOverview:
            WidgetMonthOverviewContent(title: title, summary: summary, language: languageCode, accent: accent)
        case .featuredDevice:
            WidgetFeaturedDeviceContent(title: title, summary: summary, date: date, family: family,
                                        language: languageCode, accent: accent)
        default:
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Label(title, systemImage: metricSymbol).font(.caption.weight(.semibold)).lineLimit(2)
                        .minimumScaleFactor(0.75)
                    if isChristmas {
                        Spacer(minLength: 2)
                        WidgetChristmasTreeBadge()
                            .accessibilityHidden(true)
                    }
                }
                Text(primaryValueText).font(.title2.weight(.bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.55)
                trend(height: metric == .timelineBars ? 26 : 15)
                #if os(iOS)
                if family == .systemMedium, metric == .today, dayOffset == 0, let summary {
                    Label("\(summary.sessions)", systemImage: "play.circle").font(.caption)
                }
                #endif
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var metricSymbol: String {
        switch metric {
        case .avgVolume: return "speaker.wave.2"
        case .featuredDevice: return "star.fill"
        case .monthOverview: return "calendar"
        default: return "headphones"
        }
    }

    private var primaryValueText: String {
        if metric == .avgVolume {
            guard let db = summary?.avgDb, db > 0 else { return "—" }
            return "\(Int(db.rounded())) dB"
        }
        return durationText
    }

    #if os(watchOS)
    private var cornerAccessory: some View {
        Text(primaryValueText)
            .font(.headline.monospacedDigit())
            .widgetCurvesContent()
            .widgetLabel {
                if let battery = watchBatteryLevelPercent(), metric == .today {
                    Text("\(title) · \(battery)%")
                } else {
                    Text(title)
                }
            }
    }
    #endif

    @ViewBuilder private func trend(height: CGFloat) -> some View {
        if !series.isEmpty {
            let maximum = max(1, series.max() ?? 1)
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(series.enumerated()), id: \.offset) { idx, seconds in
                    let barColor: Color = isChristmas
                        ? (idx % 2 == 0 ? Color(red: 0.94, green: 0.30, blue: 0.34) : Color(red: 0.97, green: 0.79, blue: 0.43))
                        : .teal
                    Capsule().fill(barColor.opacity(seconds > 0 ? 1 : 0.25))
                        .frame(height: 2 + height * CGFloat(seconds / maximum))
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private var circularAccessory: some View {
        ViewThatFits {
            VStack(spacing: 1) {
                Image(systemName: metricSymbol)
                Text(primaryValueText)
            }
            .fixedSize()
            if metric != .avgVolume, let duration, duration >= 3600 {
                let minutes = Int(duration / 60)
                VStack(spacing: 0) {
                    Text("\(minutes / 60)h")
                    Text("\(minutes % 60)m")
                }
            }
            Text(primaryValueText)
        }
        .font(.caption2.weight(.semibold).monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { AccessoryWidgetBackground() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(primaryValueText)")
    }

    private var rectangularAccessory: some View {
        ViewThatFits(in: .vertical) {
            #if os(watchOS)
            if let name = mostUsedHeadphone {
                accessorySummary {
                    // 先缩短“最常用”的标记，设备名仍放不下时换成趋势图。
                    let caption = "\(ListeningWidgetCopy(language: languageCode).mostUsed) · \(name)"
                    ViewThatFits(in: .horizontal) {
                        Text(caption)
                            .font(.caption2)
                            .fixedSize()
                        Label(name, systemImage: "star.fill")
                            .font(.caption2)
                            .fixedSize()
                            .accessibilityLabel(caption)
                        trend(height: 8)
                    }
                }
            }
            #endif
            if !series.isEmpty {
                accessorySummary { trend(height: 8) }
            }
            accessorySummary { EmptyView() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func accessorySummary<Detail: View>(@ViewBuilder detail: () -> Detail) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Text(title).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
                #if os(watchOS)
                if metric == .today, let battery = watchBatteryLevelPercent() {
                    Spacer(minLength: 2)
                    Text("\(battery)%").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
                #endif
            }
            Text(primaryValueText).font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.65)
            detail()
        }
    }

    #if os(watchOS)
    private var mostUsedHeadphone: String? {
        // 快照达到同步上限时可能省略其他耳机，保留总览以免误报最常用设备。
        guard let headphones = summary?.headphones, headphones.count < ListeningSnapshot.watchHeadphoneLimit else {
            return nil
        }
        let totals: [Double]
        switch metric {
        case .today:
            guard summary?.includesToday(date) == true else { return nil }
            totals = headphones.map(\.todaySeconds)
        case .week:
            guard !days.isEmpty, dayOffset < 7 else { return nil }
            let histories = headphones.compactMap(\.dailySeconds)
            guard histories.count == headphones.count, histories.allSatisfy({ $0.count == 7 }) else { return nil }
            totals = histories.map { $0.dropFirst(dayOffset).reduce(0, +) }
        default:
            return nil
        }
        guard let (device, total) = zip(headphones, totals).max(by: { $0.1 < $1.1 }), total > 0 else { return nil }
        return device.name
    }
    #endif

    private var durationText: String {
        guard let duration else { return "—" }
        let minutes = Int(duration / 60)
        return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m"
    }
}

/// 开源精选圣诞树小组件徽标（与全端共享 Site Christmas Tree · MIT License 插画资源）。
private struct WidgetChristmasTreeBadge: View {
    #if canImport(UIKit)
    private static let artwork: UIImage? = {
        guard let url = Bundle.main.url(forResource: "christmas-tree", withExtension: "png") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()
    #endif

    var body: some View {
        Group {
            #if canImport(UIKit)
            if let artwork = Self.artwork {
                Image(uiImage: artwork)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(systemName: "sparkles")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color(red: 0.97, green: 0.79, blue: 0.43))
            }
            #else
            Image(systemName: "sparkles")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color(red: 0.97, green: 0.79, blue: 0.43))
            #endif
        }
        .frame(width: 18, height: 20)
    }
}
