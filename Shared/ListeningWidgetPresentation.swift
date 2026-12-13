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
        if family == .accessoryInline {
            Label("\(title) \(durationText)", systemImage: "headphones")
        } else if family == .accessoryCircular {
            circularAccessory
        } else if family == .accessoryRectangular {
            rectangularAccessory
        } else {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Label(title, systemImage: "headphones").font(.caption.weight(.semibold)).lineLimit(2)
                        .minimumScaleFactor(0.75)
                    if isChristmas {
                        Spacer(minLength: 2)
                        WidgetChristmasTreeBadge()
                            .accessibilityHidden(true)
                    }
                }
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
                Image(systemName: "headphones")
                Text(durationText)
            }
            .fixedSize()
            if let duration, duration >= 3600 {
                let minutes = Int(duration / 60)
                VStack(spacing: 0) {
                    Text("\(minutes / 60)h")
                    Text("\(minutes % 60)m")
                }
            }
            Text(durationText)
        }
        .font(.caption2.weight(.semibold).monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { AccessoryWidgetBackground() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(durationText)")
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
            Text(title).font(.caption2.weight(.semibold)).lineLimit(2).minimumScaleFactor(0.75)
            Text(durationText).font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.65)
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

/// 独立紧凑矢量圣诞树徽标（供共享 WidgetKit Extension 渲染，不依赖主包动态画布模块）。
private struct WidgetChristmasTreeBadge: View {
    var body: some View {
        ZStack {
            Canvas { graphics, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5
                graphics.fill(
                    Path(roundedRect: CGRect(x: cx - w * 0.08, y: h * 0.78, width: w * 0.16, height: h * 0.18), cornerRadius: 1),
                    with: .color(Color(red: 0.45, green: 0.25, blue: 0.15))
                )
                for (top, bot, hw) in [(0.16, 0.42, 0.23), (0.32, 0.62, 0.34), (0.50, 0.80, 0.44)] as [(CGFloat, CGFloat, CGFloat)] {
                    var path = Path()
                    path.move(to: CGPoint(x: cx, y: h * top))
                    path.addLine(to: CGPoint(x: cx + w * hw, y: h * bot))
                    path.addLine(to: CGPoint(x: cx - w * hw, y: h * bot))
                    path.closeSubpath()
                    graphics.fill(path, with: .color(Color(red: 0.13, green: 0.56, blue: 0.34)))
                }
                graphics.fill(
                    Path(ellipseIn: CGRect(x: cx - w * 0.11, y: h * 0.04, width: w * 0.22, height: h * 0.22)),
                    with: .color(Color(red: 0.99, green: 0.84, blue: 0.38))
                )
                for (dx, dy, c) in [(-0.14, 0.48, Color(red: 0.94, green: 0.28, blue: 0.33)),
                                    (0.14, 0.68, Color(red: 0.98, green: 0.82, blue: 0.40))] as [(CGFloat, CGFloat, Color)] {
                    graphics.fill(
                        Path(ellipseIn: CGRect(x: cx + w * dx - 1.3, y: h * dy - 1.3, width: 2.6, height: 2.6)),
                        with: .color(c)
                    )
                }
            }
        }
        .frame(width: 15, height: 18)
    }
}
