import SwiftUI
import WidgetKit

enum WidgetMetric: String, CaseIterable {
    case today, week, total, hours

    func title(language: String) -> String {
        let text = ListeningWidgetCopy(language: language)
        switch self {
        case .today: return text.today
        case .week: return text.week
        case .total: return text.total
        case .hours: return text.hours
        }
    }
}

struct ListeningWidgetPresentation: View {
    let summary: ListeningSnapshot?
    let date: Date
    let metric: WidgetMetric
    let family: WidgetFamily
    var language: String? = nil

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
        guard summary.includesToday(date) else { return nil }
        #endif
        switch metric {
        case .today, .hours: return summary.includesToday(date) ? summary.todaySeconds : 0
        case .week:
            let recent = days
            return recent.isEmpty ? nil : recent.reduce(0, +)
        case .total: return summary.totalSeconds
        }
    }

    private var series: [Double] {
        switch metric {
        case .today, .week, .total: return days
        case .hours: return summary?.includesToday(date) == true ? summary?.hourlySeconds ?? [] : []
        }
    }

    private var languageCode: String {
        language ?? summary?.language ?? L10n.language
    }

    private var title: String { metric.title(language: languageCode) }

    var body: some View {
        content.privacySensitive()
            .environment(\.locale, Locale(identifier: languageCode))
            .environment(\.layoutDirection, L10n.isRightToLeft(languageCode) ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder private var content: some View {
        #if os(watchOS)
        if family == .accessoryCircular {
            watchCircular
        } else if family == .accessoryRectangular {
            watchRectangular
        } else {
            standardContent
        }
        #else
        standardContent
        #endif
    }

    @ViewBuilder private var standardContent: some View {
        if family == .accessoryInline {
            Label("\(title) \(durationText)", systemImage: "headphones")
        } else if family == .accessoryCircular {
            VStack(spacing: 2) {
                Image(systemName: "headphones").font(.caption)
                Text(durationText).font(.caption2.weight(.semibold)).minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { AccessoryWidgetBackground() }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                Label(title, systemImage: "headphones").font(.caption.weight(.semibold)).lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(durationText).font(.title2.weight(.bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.55)
                trend(height: 15)
                #if os(iOS)
                if family == .systemMedium, metric == .today, dayOffset == 0, let summary {
                    Label("\(summary.sessions)", systemImage: "play.circle").font(.caption)
                }
                #endif
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private func trend(height: CGFloat) -> some View {
        if !series.isEmpty {
            let maximum = max(1, series.max() ?? 1)
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(series.enumerated()), id: \.offset) { _, seconds in
                    Capsule().fill(.teal.opacity(seconds > 0 ? 1 : 0.25))
                        .frame(height: 2 + height * CGFloat(seconds / maximum))
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
        }
    }

    #if os(watchOS)
    private var watchCircular: some View {
        VStack(spacing: 1) {
            Image(systemName: "headphones").font(.caption2)
            ViewThatFits(in: .horizontal) {
                Text(durationText).fixedSize()
                if let duration, duration >= 3600 {
                    let minutes = Int(duration / 60)
                    VStack(spacing: 0) {
                        Text("\(minutes / 60)h").lineLimit(1).minimumScaleFactor(0.65)
                        Text("\(minutes % 60)m")
                    }
                }
            }
            .font(.caption2.weight(.semibold).monospacedDigit())
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { AccessoryWidgetBackground() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(durationText)")
    }

    private var watchRectangular: some View {
        ViewThatFits(in: .vertical) {
            if let name = mostUsedHeadphone {
                watchRectangle {
                    Text("\(ListeningWidgetCopy(language: languageCode).mostUsed) · \(name)")
                        .font(.caption2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            if !series.isEmpty {
                watchRectangle { trend(height: 8) }
            }
            watchRectangle { EmptyView() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func watchRectangle<Detail: View>(@ViewBuilder detail: () -> Detail) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            Text(durationText).font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.65)
            detail()
        }
    }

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
