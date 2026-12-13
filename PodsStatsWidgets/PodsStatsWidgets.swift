import SwiftUI
import WidgetKit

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
        let summary = ListeningSnapshot.load()
        completion(Timeline(entries: [
            ListeningEntry(date: now, summary: summary),
            ListeningEntry(date: nextDay, summary: summary)
        ], policy: .after(nextDay.addingTimeInterval(300))))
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
        let content = ListeningWidgetPresentation(summary: entry.summary, date: entry.date, metric: metric, family: family, isChristmas: isChristmas)
        #if os(watchOS)
        content.containerBackground(.background, for: .widget)
        #else
        if #available(iOSApplicationExtension 17, *) {
            if style == "christmas" || (style == "followApp" && appTheme == "christmas") {
                content
                    .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                    .containerBackground(for: .widget) {
                        ZStack {
                            LinearGradient(
                                colors: [Color(red: 0.06, green: 0.14, blue: 0.10), Color(red: 0.14, green: 0.05, blue: 0.07)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            RadialGradient(
                                colors: [Color(red: 0.97, green: 0.79, blue: 0.43).opacity(0.24), .clear],
                                center: .topTrailing, startRadius: 4, endRadius: 120
                            )
                        }
                    }
            } else {
                switch style {
                case "frostedLight":
                    content
                        .foregroundStyle(Color(red: 0.08, green: 0.14, blue: 0.18))
                        .containerBackground(for: .widget) {
                            LinearGradient(colors: [Color.white.opacity(0.92), Color(red: 0.88, green: 0.94, blue: 0.98).opacity(0.86)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                case "frostedDark":
                    content
                        .foregroundStyle(Color.white)
                        .containerBackground(for: .widget) {
                            LinearGradient(colors: [Color(white: 0.12), Color(white: 0.05)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        }
                case "transparent":
                    content.containerBackground(.clear, for: .widget)
                default:
                    content.containerBackground(.background, for: .widget)
                }
            }
        } else {
            content.padding(family == .systemSmall || family == .systemMedium ? 14 : 0)
        }
        #endif
    }
}

private protocol ListeningWidgetKind {
    static var metric: WidgetMetric { get }
}

private enum TodayKind: ListeningWidgetKind { static let metric = WidgetMetric.today }
private enum WeekKind: ListeningWidgetKind { static let metric = WidgetMetric.week }
private enum TotalKind: ListeningWidgetKind { static let metric = WidgetMetric.total }
private enum HoursKind: ListeningWidgetKind { static let metric = WidgetMetric.hours }

private struct ListeningWidget<Kind: ListeningWidgetKind>: Widget {
    private var metric: WidgetMetric { Kind.metric }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PodHours.\(metric.rawValue)", provider: ListeningProvider()) { entry in
            ListeningWidgetView(entry: entry, metric: metric)
        }
        .configurationDisplayName(metric.title(language: ListeningSnapshot.load()?.language ?? L10n.language))
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
        #if os(watchOS)
        [.accessoryInline, .accessoryCircular, .accessoryRectangular]
        #else
        [.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular]
        #endif
    }
}

@main
struct PodsStatsWidgets: WidgetBundle {
    var body: some Widget {
        ListeningWidget<TodayKind>()
        ListeningWidget<WeekKind>()
        #if os(iOS)
        ListeningWidget<TotalKind>()
        ListeningWidget<HoursKind>()
        if #available(iOSApplicationExtension 16.2, *) {
            ListeningLiveActivityWidget()
        }
        #endif
    }
}
