#if os(iOS)
import ActivityKit
import SwiftUI
import WidgetKit

@available(iOSApplicationExtension 16.2, *)
struct ListeningLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ListeningActivityAttributes.self) { context in
            let summary = ListeningLiveActivitySummary(context: context)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    summary.icon
                        .font(.headline)
                        .foregroundStyle(summary.tint)
                        .frame(width: 34, height: 34)
                        .background(summary.tint.opacity(0.14), in: Circle())
                        .accessibilityHidden(true)
                    Text(summary.title).font(.headline).lineLimit(2)
                    Spacer(minLength: 2)
                    summary.duration
                        .font(.system(.title3, design: .rounded, weight: .semibold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .layoutPriority(1)
                }
                summary.details
            }
            .padding()
            .environment(\.layoutDirection, summary.direction)
            .widgetURL(ListeningActivityAttributes.summaryURL)
        } dynamicIsland: { context in
            let summary = ListeningLiveActivitySummary(context: context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label { Text(summary.title) } icon: { summary.icon.foregroundStyle(summary.tint) }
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
                        .environment(\.layoutDirection, summary.direction)
                }
            } compactLeading: {
                summary.icon.font(.caption.weight(.semibold))
                    .foregroundStyle(summary.tint)
            } compactTrailing: {
                summary.compactDuration.font(.caption2.weight(.semibold).monospacedDigit())
            } minimal: {
                summary.icon.font(.caption.weight(.semibold))
                    .foregroundStyle(summary.tint)
                    .accessibilityLabel(summary.title)
            }
            .widgetURL(ListeningActivityAttributes.summaryURL)
            .keylineTint(summary.tint)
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
    var direction: LayoutDirection { L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight }
    var tint: Color {
        if stale { return .orange }
        return ListeningSnapshot.loadAppTheme() == "christmas"
            ? Color(red: 0.94, green: 0.30, blue: 0.34)
            : .teal
    }
    private var progress: Double? {
        guard state.goalMinutes > 0 else { return nil }
        return max(0, state.seconds / (Double(state.goalMinutes) * 60))
    }

    @ViewBuilder var duration: some View {
        if !stale {
            Text(formattedDuration).privacySensitive()
        }
    }

    @ViewBuilder var compactDuration: some View {
        if stale {
            Image(systemName: "arrow.clockwise").accessibilityLabel(refreshTitle)
        } else {
            Text(compactTime)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityLabel(formattedDuration)
                .privacySensitive()
        }
    }

    @ViewBuilder var details: some View {
        if stale {
            Text(refreshTitle).font(.caption).foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if let progress {
                    ProgressView(value: min(1, progress))
                        .tint(tint)
                        .accessibilityLabel(L10n.text("每日时长目标", language: language))
                        .privacySensitive()
                }
                HStack(spacing: 6) {
                    Text(String(format: L10n.text("更新于 %@", language: language), locale: locale,
                                state.updatedAt.formatted(.dateTime.hour().minute().locale(locale))))
                        .foregroundStyle(.secondary)
                    if let progress {
                        Spacer(minLength: 0)
                        Label(progress.formatted(.percent.precision(.fractionLength(0)).locale(locale)),
                              systemImage: "target")
                            .monospacedDigit()
                            .privacySensitive()
                    }
                }
                .font(.caption)
            }
        }
    }

    /// 紧凑区域用小时与分钟，避免长单位名称挤占摄像头两侧的空间。
    private var compactTime: String {
        guard state.seconds >= 3_600 else { return formattedDuration }
        let minutes = Int(state.seconds / 60)
        return String(format: "%d:%02d", locale: locale, minutes / 60, minutes % 60)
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
