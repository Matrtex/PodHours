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

private enum WidgetMetric: String {
    case today, week, total, hours

    var title: String {
        switch self {
        case .today: return "Today’s listening"
        case .week: return "Last 7 days"
        case .total: return "All headphone time"
        case .hours: return "Listening by hour"
        }
    }

    var chinese: String {
        switch self {
        case .today: return "今日聆听"
        case .week: return "近 7 天"
        case .total: return "累计聆听"
        case .hours: return "当日时段"
        }
    }
}

private struct ListeningWidgetView: View {
    let entry: ListeningEntry
    let metric: WidgetMetric
    @Environment(\.widgetFamily) private var family

    private var dayOffset: Int {
        guard let day = entry.summary?.day else { return 0 }
        let calendar = Calendar.current
        return max(0, calendar.dateComponents([.day], from: day, to: calendar.startOfDay(for: entry.date)).day ?? 0)
    }

    private var days: [Double] {
        let offset = min(7, dayOffset)
        return Array((entry.summary?.dailySeconds ?? []).dropFirst(offset)) + Array(repeating: 0, count: offset)
    }

    private var duration: Double? {
        guard let summary = entry.summary else { return nil }
        switch metric {
        case .today, .hours: return dayOffset == 0 ? summary.todaySeconds : 0
        case .week: return days.reduce(0, +)
        case .total: return summary.totalSeconds
        }
    }

    private var series: [Double] {
        switch metric {
        case .today, .week, .total: return days
        case .hours: return dayOffset == 0 ? entry.summary?.hourlySeconds ?? [] : []
        }
    }

    private var title: String {
        let language = entry.summary?.language ?? Locale.current.identifier
        if language.hasPrefix("zh-Hant") {
            switch metric {
            case .today: return "今日聆聽"
            case .week: return "近 7 天"
            case .total: return "累計聆聽"
            case .hours: return "當日時段"
            }
        }
        return language.hasPrefix("zh") ? metric.chinese : metric.title
    }

    var body: some View {
        #if os(watchOS)
        content.containerBackground(.background, for: .widget)
        #else
        if #available(iOSApplicationExtension 17, *) {
            content.containerBackground(.background, for: .widget)
        } else {
            content.padding(family == .systemSmall || family == .systemMedium ? 14 : 0)
        }
        #endif
    }

    @ViewBuilder private var content: some View {
        if family == .accessoryInline {
            Label("\(title) \(durationText)", systemImage: "headphones").privacySensitive()
        } else if family == .accessoryCircular {
            VStack(spacing: 2) {
                Image(systemName: "headphones").font(.caption)
                Text(durationText).font(.caption2.weight(.semibold)).minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { AccessoryWidgetBackground() }
            .privacySensitive()
        } else {
            VStack(alignment: .leading, spacing: 5) {
                Label(title, systemImage: "headphones").font(.caption.weight(.semibold)).lineLimit(1)
                Text(durationText).font(.title2.weight(.bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.55)
                if !series.isEmpty {
                    let maximum = max(1, series.max() ?? 1)
                    HStack(alignment: .bottom, spacing: 2) {
                        ForEach(Array(series.enumerated()), id: \.offset) { _, seconds in
                            Capsule().fill(.teal.opacity(seconds > 0 ? 1 : 0.25))
                                .frame(height: CGFloat(2 + 15 * seconds / maximum))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .accessibilityHidden(true)
                }
                #if os(iOS)
                if family == .systemMedium, metric == .today, dayOffset == 0, let snapshot = entry.summary {
                    Label("\(snapshot.sessions)", systemImage: "play.circle").font(.caption)
                }
                #endif
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .privacySensitive()
        }
    }

    private var durationText: String {
        guard let duration else { return "—" }
        let minutes = Int(duration / 60)
        return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m"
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
        .configurationDisplayName(metric.title)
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
        #endif
    }
}
