// 概览页子组件：日期切换条、每日心情卡片、目标圆环与本周预览对比柱图。

import SwiftUI

/// 每天只记录一次心情，数据保存在本机。
final class MoodStore: ObservableObject {
    static let moods: [(emoji: String, label: String)] = [
        ("😄", "开心"), ("😌", "平静"), ("🎧", "沉浸"), ("😫", "疲惫"), ("😴", "困倦"),
    ]
    @Published var entries: [String: Int] = [:]
    private let key = "mood.entries.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            entries = decoded
        }
    }

    func setMood(_ index: Int, forDay day: String) {
        if entries[day] == index {
            entries[day] = nil
        } else {
            entries[day] = index
        }
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

/// 日期选择和返回锚点共用一个玻璃容器，月份名称过长或开大字号时将操作移到第二行。
struct TodayDateControls: View {
    @Binding var day: Date
    let range: ClosedRange<Date>
    let calendar: Calendar
    let anchorTitle: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if #available(iOS 26, *), !reduceTransparency {
                GlassEffectContainer(spacing: 6) { controls }
            } else {
                controls
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.88), value: day == range.upperBound)
    }

    private var controls: some View {
        let previous = dayButton(offset: -1, title: "前一天", symbol: "chevron.backward")
        let next = dayButton(offset: 1, title: "后一天", symbol: "chevron.forward")
        let datePicker = DatePicker(L10n.text("选择日期"), selection: $day, in: range, displayedComponents: .date)
            .datePickerStyle(.compact)
            .labelsHidden()
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.locale, L10n.locale)
            .disabled(range.lowerBound == range.upperBound)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                previous
                datePicker
                next
                anchorButton
            }
            .fixedSize(horizontal: true, vertical: false)
            HStack(spacing: 10) {
                previous
                datePicker
                next
                anchorButton.labelStyle(.iconOnly)
            }
            .fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 10) {
                datePicker
                HStack(spacing: 10) {
                    previous
                    next
                    anchorButton
                }
            }
        }
    }

    @ViewBuilder private var anchorButton: some View {
        if day != range.upperBound {
            Button { day = range.upperBound } label: {
                Label(anchorTitle, systemImage: "calendar")
                    .font(.subheadline.weight(.semibold))
            }
            .listeningActionStyle()
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .transition(.opacity)
        }
    }

    private func dayButton(offset: Int, title: String, symbol: String) -> some View {
        let target = calendar.date(byAdding: .day, value: offset, to: day)
            .map { calendar.startOfDay(for: $0) }
            .flatMap { range.contains($0) ? $0 : nil }
        return Button {
            if let target { day = target }
        } label: {
            Image(systemName: symbol)
        }
        .buttonStyle(ListeningCircleButtonStyle(size: 38))
        .foregroundStyle(target == nil ? ListeningTheme.secondary : ListeningTheme.accent)
        .opacity(target == nil ? 0.45 : 1)
        .disabled(target == nil)
        .accessibilityLabel(L10n.text(title))
    }
}

// 每日心情记录卡片
struct TodayMoodCard: View {
    let day: Date
    let isToday: Bool
    @StateObject private var mood = MoodStore()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let calendar = Calendar(identifier: .gregorian)
        let dayKey = Fmt.dayKey(day)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6),
                            count: typeSize.isAccessibilitySize ? 2 : 5)
        VStack(alignment: .leading, spacing: 12) {
            Label(L10n.text(isToday ? "今日心情" : "当日心情"), systemImage: "face.smiling")
                .listeningSectionHeading()
                .foregroundStyle(ListeningTheme.rose)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Array(MoodStore.moods.enumerated()), id: \.offset) { index, choice in
                    let isSelected = mood.entries[dayKey] == index
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.72)) {
                            mood.setMood(index, forDay: dayKey)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(choice.emoji).font(.title2)
                            Text(L10n.text(choice.label))
                                .font(.caption2.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? ListeningTheme.rose : ListeningTheme.secondary)
                        }
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            isSelected ? ListeningTheme.rose.opacity(0.18) : ListeningTheme.surface.opacity(0.45),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isSelected ? ListeningTheme.rose.opacity(0.45) : ListeningTheme.border.opacity(0.4), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(ListeningPressStyle())
                    .accessibilityLabel(L10n.text(choice.label))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            HStack(spacing: 6) {
                ForEach((0..<7).reversed(), id: \.self) { offset in
                    let date = calendar.date(byAdding: .day, value: -offset, to: day)!
                    let key = Fmt.dayKey(date)
                    let entryIndex = mood.entries[key]
                    VStack(spacing: 3) {
                        Text(entryIndex.map { MoodStore.moods[$0].emoji } ?? "·")
                            .font(.caption)
                        Text(offset == 0 && isToday ? L10n.text("今") : "\(calendar.component(.day, from: date))")
                            .font(.caption2).foregroundStyle(ListeningTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Fmt.date(date))
                    .accessibilityValue(entryIndex.map { L10n.text(MoodStore.moods[$0].label) } ?? L10n.text("暂无数据"))
                }
            }
            .padding(.top, 2)
        }
        .listeningPanel()
    }
}

/// 大字号和窄分屏时目标环独占一行，避免挤压最重要的聆听时长。
struct TodayProgress: View {
    let title: String
    let seconds: Double
    let comparison: String?
    let goalMinutes: Int
    let accent: Color
    let highlight: Color
    @Environment(\.listeningContentWidth) private var width
    @ScaledMetric(relativeTo: .body) private var pairedWidth: CGFloat = 332

    var body: some View {
        let paired = width >= pairedWidth
        let layout = paired
            ? AnyLayout(HStackLayout(spacing: 14))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        layout {
            ListeningSummary(title: title, seconds: seconds, detail: comparison, tint: accent)
            if goalMinutes > 0 {
                TodayGoal(seconds: seconds, target: Double(goalMinutes) * 60, compact: paired,
                          accent: accent, highlight: highlight)
            }
        }
    }
}

struct TodayGoal: View {
    let seconds: Double
    let target: Double
    let compact: Bool
    let accent: Color
    let highlight: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        let fraction = seconds / target
        let progress = (hasAppeared || reduceMotion) ? min(fraction, 1) : 0
        let ringColor = fraction >= 1 ? ListeningTheme.mint : accent
        let layout = compact
            ? AnyLayout(VStackLayout(spacing: 5))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            ZStack {
                Circle().fill(ringColor.opacity(0.06))
                Circle().stroke(ringColor.opacity(0.15), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(AngularGradient(colors: [ringColor, highlight, ringColor], center: .center),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .spring(response: 0.48, dampingFraction: 0.92), value: progress)
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.system(.subheadline, design: .rounded, weight: .bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: fraction)
                    .padding(8)
            }
            .frame(width: 76, height: 76)

            VStack(alignment: compact ? .center : .leading, spacing: 2) {
                Text(L10n.text("每日时长目标"))
                    .font(.caption2.weight(.medium))
                Text(Fmt.hm(target))
                    .font(.caption2.monospacedDigit())
            }
            .foregroundStyle(ListeningTheme.secondary)
            .multilineTextAlignment(compact ? .center : .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("每日时长目标"))
        .accessibilityValue("\(Fmt.hm(seconds)) / \(Fmt.hm(target))")
        .onAppear { hasAppeared = true }
    }
}

// 最近 7 天柱状分布视图（支持点选单日查看本周占比与上周同日对比）
struct TodayWeekChart: View {
    struct Day: Identifiable {
        let date: Date
        let seconds: Double?
        var previousWeekSeconds: Double? = nil
        var id: Date { date }
        var duration: String { seconds.map(Fmt.hm) ?? "—" }
    }

    let days: [Day]
    let calendar: Calendar
    let openDetail: (Date) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var hasAppeared = false
    @State private var focusedDate: Date?

    private var activeDay: Day? {
        if let focusedDate, let found = days.first(where: { $0.date == focusedDate }) {
            return found
        }
        return days.last
    }

    var body: some View {
        let maximum = max(days.compactMap(\.seconds).max() ?? 0, 1)
        let weekTotal = days.compactMap(\.seconds).reduce(0, +)
        let list = typeSize >= .xxLarge
        let layout = list
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        let accent = ListeningTheme.accent
        let highlight = ListeningTheme.highlight
        VStack(alignment: .leading, spacing: 12) {
            layout {
                ForEach(days) { day in
                    let isFocused = activeDay?.date == day.date
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        if list {
                            openDetail(day.date)
                        } else {
                            focusedDate = day.date
                        }
                    } label: {
                        if list {
                            LabeledContent(Fmt.date(day.date), value: day.duration)
                                .font(.subheadline.monospacedDigit())
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        } else {
                            column(day, fraction: (day.seconds ?? 0) / maximum, current: isFocused,
                                   accent: accent, highlight: highlight)
                        }
                    }
                    .buttonStyle(ListeningPressStyle())
                    .disabled(day.seconds == nil)
                    .accessibilityLabel(Fmt.date(day.date))
                    .accessibilityValue(day.seconds == nil ? L10n.text("暂无数据") : day.duration)
                }
            }

            if !list, let day = activeDay, let sec = day.seconds {
                let share = weekTotal > 0 ? sec / weekTotal : 0
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(Fmt.date(day.date)) · \(Fmt.hm(sec))")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                        HStack(spacing: 8) {
                            Text(L10n.format("占本周 %@", share.formatted(.percent.precision(.fractionLength(0)))))
                                .foregroundStyle(accent)
                            if let prev = day.previousWeekSeconds {
                                let delta = sec - prev
                                Text("·")
                                    .foregroundStyle(ListeningTheme.secondary)
                                Text(deltaText(delta))
                                    .foregroundStyle(delta >= 0 ? ListeningTheme.mint : ListeningTheme.amber)
                            }
                        }
                        .font(.caption.monospacedDigit())
                    }
                    Spacer()
                    if sec > 0 {
                        Button {
                            openDetail(day.date)
                        } label: {
                            Label(L10n.text("明细"), systemImage: "chevron.forward")
                                .font(.caption.weight(.semibold))
                        }
                        .listeningActionStyle()
                        .buttonBorderShape(.capsule)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(ListeningTheme.surface.opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .onAppear { hasAppeared = true }
    }

    private func deltaText(_ delta: Double) -> String {
        if abs(delta) < 60 { return L10n.text("与上周同日持平") }
        let key = delta > 0 ? "较上周同日 +%@" : "较上周同日 -%@"
        return L10n.format(key, Fmt.hm(abs(delta)))
    }

    private func column(_ day: Day, fraction: Double, current: Bool, accent: Color, highlight: Color) -> some View {
        let height: CGFloat = 78
        let fill = current ? [highlight, accent] : [accent.opacity(0.84), accent.opacity(0.42)]
        let progress = hasAppeared || reduceMotion ? fraction : 0
        return VStack(spacing: 6) {
            if day.seconds == nil {
                Text("—").font(.caption).foregroundStyle(ListeningTheme.secondary)
                    .frame(height: height)
            } else {
                Capsule()
                    .fill(accent.opacity(0.09))
                    .overlay(alignment: .bottom) {
                        Capsule()
                            .fill(LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom))
                            .frame(height: height * CGFloat(progress))
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: progress)
                    }
                    .frame(width: 17, height: height)
            }
            Text(day.date.formatted(.dateTime.weekday(.abbreviated).locale(L10n.locale)))
                .font(.caption2.weight(.medium))
                .foregroundStyle(ListeningTheme.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(calendar.component(.day, from: day.date), format: .number.locale(L10n.locale))
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(current ? accent : ListeningTheme.text)
                .frame(minWidth: 26, minHeight: 26)
                .background(accent.opacity(current ? 0.15 : 0), in: Circle())
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}
