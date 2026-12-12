#if os(iOS)
import ActivityKit
import SwiftUI
import WidgetKit

@available(iOSApplicationExtension 16.2, *)
struct ListeningLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ListeningActivityAttributes.self) { context in
            let summary = ListeningLiveActivitySummary(context: context)
            HStack(spacing: 12) {
                summary.icon.font(.title2)
                VStack(alignment: .leading, spacing: 4) {
                    Text(summary.title).font(.headline)
                    summary.details
                }
                Spacer(minLength: 4)
                summary.duration
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .layoutPriority(1)
            }
            .padding()
            .widgetURL(ListeningActivityAttributes.summaryURL)
        } dynamicIsland: { context in
            let summary = ListeningLiveActivitySummary(context: context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(summary.title, systemImage: "headphones")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    summary.duration.font(.headline.monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    summary.details
                }
            } compactLeading: {
                summary.icon.font(.caption.weight(.semibold))
            } compactTrailing: {
                summary.compactDuration.font(.caption2.weight(.semibold).monospacedDigit())
            } minimal: {
                summary.icon.font(.caption.weight(.semibold))
                    .accessibilityLabel(summary.title)
            }
            .widgetURL(ListeningActivityAttributes.summaryURL)
            .keylineTint(.teal)
        }
    }
}

@available(iOSApplicationExtension 16.2, *)
private struct ListeningLiveActivitySummary {
    let context: ActivityViewContext<ListeningActivityAttributes>

    private var state: ListeningActivityAttributes.ContentState { context.state }
    private var language: String { state.language }
    private var locale: Locale { Locale(identifier: language) }
    private var stale: Bool { context.isStale || !Calendar.current.isDateInToday(context.attributes.day) }
    private var refreshTitle: String { L10n.text("打开 App 刷新", language: language) }
    var title: String { L10n.text("今日聆听", language: language) }
    var icon: Image { Image(systemName: stale ? "clock" : "headphones") }

    @ViewBuilder var duration: some View {
        if !stale {
            Text(formattedDuration).privacySensitive()
        }
    }

    @ViewBuilder var compactDuration: some View {
        if stale {
            Image(systemName: "arrow.clockwise").accessibilityLabel(refreshTitle)
        } else {
            Text(formattedDuration)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .privacySensitive()
        }
    }

    @ViewBuilder var details: some View {
        if stale {
            Text(refreshTitle).font(.caption).foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                if state.goalMinutes > 0 {
                    ProgressView(value: min(state.seconds, Double(state.goalMinutes) * 60),
                                 total: Double(state.goalMinutes) * 60)
                        .tint(.teal)
                        .accessibilityLabel(L10n.text("每日时长目标", language: language))
                        .privacySensitive()
                }
                Text(String(format: L10n.text("更新于 %@", language: language), locale: locale,
                            state.updatedAt.formatted(.dateTime.hour().minute().locale(locale))))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var formattedDuration: String {
        var calendar = Calendar.current
        calendar.locale = locale
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.allowedUnits = state.seconds >= 60 ? [.hour, .minute] : [.second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: state.seconds) ?? "—"
    }
}
#endif
