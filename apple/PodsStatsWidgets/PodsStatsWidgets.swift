// iOS 桌面/锁屏小组件与 watchOS 14 款表盘复杂功能统一入口。

import SwiftUI
import WidgetKit
#if canImport(UIKit)
import UIKit
#endif

private struct ListeningEntry: TimelineEntry {
    let date: Date
    let summary: ListeningSnapshot?
}

private struct ListeningProvider: TimelineProvider {
    func placeholder(in context: Context) -> ListeningEntry { ListeningEntry(date: .now, summary: nil) }

    func getSnapshot(in context: Context, completion: @escaping (ListeningEntry) -> Void) {
        completion(ListeningEntry(date: .now, summary: ListeningSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ListeningEntry>) -> Void) {
        let now = Date()
        let nextDay = Calendar.current.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(3600)
        // watchOS 表盘电量兜底刷新间隔设为 60 分钟以平衡续航。
        #if os(watchOS)
        let refreshAt = min(nextDay, now.addingTimeInterval(3600))
        #else
        let refreshAt = nextDay.addingTimeInterval(300)
        #endif
        let summary = ListeningSnapshot.load()
        completion(Timeline(entries: [
            ListeningEntry(date: now, summary: summary),
            ListeningEntry(date: nextDay, summary: summary)
        ], policy: .after(refreshAt)))
    }
}

private struct ListeningWidgetView: View {
    let entry: ListeningEntry
    let metric: WidgetMetric
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let style = ListeningSnapshot.loadWidgetStyle()
        let appTheme = entry.summary?.themeRaw ?? ListeningSnapshot.loadAppTheme()
        let isChristmas = style == "christmas" || (style == "followApp" && appTheme == "christmas")
        let bgMode = ListeningSnapshot.loadWidgetBackgroundMode()
        let bgHex = ListeningSnapshot.loadWidgetBackgroundColorHex()
        let textShadow = ListeningSnapshot.loadWidgetTextShadow()

        let base = ListeningWidgetPresentation(
            summary: entry.summary,
            date: entry.date,
            metric: metric,
            family: family,
            isChristmas: isChristmas
        )
        let styledContent = base.shadow(color: textShadow ? Color.black.opacity(0.42) : .clear, radius: textShadow ? 2 : 0, y: textShadow ? 1 : 0)

        #if os(watchOS)
        styledContent.containerBackground(.background, for: .widget)
        #else
        if #available(iOSApplicationExtension 17, *) {
            if bgMode == "photo", let photo = loadDownsampledWidgetPhoto(maxPixelSize: 420) {
                styledContent
                    .foregroundStyle(.white)
                    .containerBackground(for: .widget) {
                        ZStack {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                            Color.black.opacity(0.32)
                        }
                    }
            } else if bgMode == "color" {
                let tint = widgetColorFromHex(bgHex)
                styledContent
                    .foregroundStyle(.white)
                    .containerBackground(for: .widget) {
                        LinearGradient(colors: [tint, tint.opacity(0.68)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
            } else if isChristmas {
                styledContent
                    .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                    .containerBackground(for: .widget) {
                        ZStack {
                            LinearGradient(
                                colors: [Color(red: 0.03, green: 0.13, blue: 0.08), Color(red: 0.17, green: 0.04, blue: 0.07)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            RadialGradient(
                                colors: [Color(red: 0.97, green: 0.79, blue: 0.43).opacity(0.28), .clear],
                                center: .topTrailing, startRadius: 4, endRadius: 120
                            )
                        }
                    }
            } else {
                switch style {
                case "frostedLight":
                    styledContent
                        .foregroundStyle(Color(red: 0.08, green: 0.14, blue: 0.18))
                        .containerBackground(for: .widget) {
                            LinearGradient(colors: [Color.white.opacity(0.92), Color(red: 0.88, green: 0.94, blue: 0.98).opacity(0.86)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                case "frostedDark":
                    styledContent
                        .foregroundStyle(Color.white)
                        .containerBackground(for: .widget) {
                            LinearGradient(colors: [Color(white: 0.12), Color(white: 0.05)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                case "transparent":
                    styledContent.containerBackground(.clear, for: .widget)
                default:
                    styledContent.containerBackground(.background, for: .widget)
                }
            }
        } else {
            styledContent.padding(family == .systemSmall || family == .systemMedium ? 14 : 0)
        }
        #endif
    }
}

private protocol ListeningWidgetKind {
    static var metric: WidgetMetric { get }
    static var supportedFamilies: [WidgetFamily] { get }
}

private enum TodayKind: ListeningWidgetKind {
    static let metric = WidgetMetric.today
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryInline, .accessoryCircular, .accessoryCorner, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

private enum WeekKind: ListeningWidgetKind {
    static let metric = WidgetMetric.week
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryInline, .accessoryCircular, .accessoryCorner, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

private enum TotalKind: ListeningWidgetKind {
    static let metric = WidgetMetric.total
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular, .accessoryCorner, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

private enum HoursKind: ListeningWidgetKind {
    static let metric = WidgetMetric.hours
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

private enum TimelineRingKind: ListeningWidgetKind {
    static let metric = WidgetMetric.timelineRing
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular]
        #else
        [.systemSmall, .systemMedium]
        #endif
    }
}

private enum TimelineBarsKind: ListeningWidgetKind {
    static let metric = WidgetMetric.timelineBars
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryRectangular]
        #else
        [.systemSmall, .systemMedium]
        #endif
    }
}

private enum TimelineListKind: ListeningWidgetKind {
    static let metric = WidgetMetric.timelineList
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryRectangular]
        #else
        [.systemSmall, .systemMedium]
        #endif
    }
}

private enum MonthOverviewKind: ListeningWidgetKind {
    static let metric = WidgetMetric.monthOverview
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryRectangular]
        #else
        [.systemMedium]
        #endif
    }
}

private enum FeaturedDeviceKind: ListeningWidgetKind {
    static let metric = WidgetMetric.featuredDevice
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular, .accessoryCorner, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium]
        #endif
    }
}

private enum AvgVolumeKind: ListeningWidgetKind {
    static let metric = WidgetMetric.avgVolume
    static var supportedFamilies: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryCircular, .accessoryCorner, .accessoryRectangular]
        #else
        [.systemSmall]
        #endif
    }
}

private struct ListeningWidget<Kind: ListeningWidgetKind>: Widget {
    private var metric: WidgetMetric { Kind.metric }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PodHours.\(metric.rawValue)", provider: ListeningProvider()) { entry in
            ListeningWidgetView(entry: entry, metric: metric)
        }
        .configurationDisplayName(metric.title(language: ListeningSnapshot.load()?.language ?? L10n.language))
        .supportedFamilies(Kind.supportedFamilies)
    }
}

@main
struct PodsStatsWidgets: WidgetBundle {
    var body: some Widget {
        #if os(watchOS)
        // watchOS 4 组覆盖 14 款表盘复杂功能：今日(4) + 近7天(4) + 平均音量(3) + 常用耳机(3) = 14 款。
        ListeningWidget<TodayKind>()
        ListeningWidget<WeekKind>()
        ListeningWidget<AvgVolumeKind>()
        ListeningWidget<FeaturedDeviceKind>()
        #else
        ListeningWidget<TodayKind>()
        ListeningWidget<WeekKind>()
        ListeningWidget<TotalKind>()
        ListeningWidget<HoursKind>()
        ListeningWidget<TimelineRingKind>()
        ListeningWidget<TimelineBarsKind>()
        ListeningWidget<TimelineListKind>()
        ListeningWidget<MonthOverviewKind>()
        ListeningWidget<FeaturedDeviceKind>()
        if #available(iOSApplicationExtension 16.2, *) {
            ListeningLiveActivityWidget()
        }
        #endif
    }
}
