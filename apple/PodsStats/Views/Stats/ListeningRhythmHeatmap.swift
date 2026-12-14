// 星期×时段聆听节律热力矩阵视图。

import SwiftUI

struct ListeningRhythmHeatmap: View {
    let library: LibraryStats
    var accent = Color.accentColor
    @State private var selection: Slot?

    private struct Slot: Equatable {
        let weekday: Int
        let block: Int
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = L10n.locale
        return calendar
    }

    var body: some View {
        let calendar = calendar
        let days = (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
        let blocks = 0..<LibraryStats.rhythmBlocksPerDay
        let slots = days.flatMap { day in blocks.map { Slot(weekday: day, block: $0) } }
        let peak = slots.max { seconds($0) < seconds($1) }
        if let peak, seconds(peak) > 0 {
            let current = selection ?? peak
            VStack(alignment: .leading, spacing: 12) {
                Label(L10n.text("聆听节奏热图"), systemImage: "square.grid.3x3")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Grid(horizontalSpacing: 4, verticalSpacing: 4) {
                    GridRow {
                        Color.clear.frame(width: 1, height: 1)
                        ForEach(blocks, id: \.self) { block in
                            Text(hour(block))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                    }
                    ForEach(days, id: \.self) { day in
                        GridRow {
                            Text(calendar.shortStandaloneWeekdaySymbols[day - 1])
                                .font(.caption2)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .accessibilityHidden(true)
                            ForEach(blocks, id: \.self) { block in
                                let slot = Slot(weekday: day, block: block)
                                cell(slot, peakSeconds: seconds(peak), current: current, calendar: calendar)
                            }
                        }
                    }
                }
                LabeledContent(label(current, calendar: calendar), value: formattedDuration(seconds(current)))
                    .font(.subheadline)
                    .monospacedDigit()
            }
            .onChange(of: library.dailyTotals) { _ in selection = nil }
        }
    }

    private func cell(_ slot: Slot, peakSeconds: Double, current: Slot, calendar: Calendar) -> some View {
        let value = seconds(slot)
        let intensity = value / peakSeconds
        let shape = RoundedRectangle(cornerRadius: 5)
        return Button {
            selection = slot
        } label: {
            shape.fill(value == 0 ? Color.secondary.opacity(0.12) : accent.opacity(0.22 + intensity * 0.65))
                .overlay { shape.strokeBorder(slot == current ? accent : .clear, lineWidth: 2) }
                .frame(maxWidth: .infinity, minHeight: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(slot, calendar: calendar))
        .accessibilityValue(formattedDuration(value))
        .accessibilityAddTraits(slot == current ? .isSelected : [])
    }

    private func seconds(_ slot: Slot) -> Double {
        library.rhythmSeconds(weekday: slot.weekday, block: slot.block)
    }

    private func hour(_ block: Int) -> String {
        String(format: "%02d:00", block * LibraryStats.rhythmIntervalHours)
    }

    private func label(_ slot: Slot, calendar: Calendar) -> String {
        "\(calendar.standaloneWeekdaySymbols[slot.weekday - 1]) · \(hour(slot.block))–\(hour(slot.block + 1))"
    }

    private func formattedDuration(_ seconds: Double) -> String {
        Self.formatter(for: L10n.locale, seconds: seconds).string(from: seconds) ?? "—"
    }

    // 按区域与秒级精度线程安全复用格式化器，避免每次重绘为数十个热力格重复创建 DateComponentsFormatter。
    private static let formatterCache = NSCache<NSString, DateComponentsFormatter>()

    private static func formatter(for locale: Locale, seconds: Double) -> DateComponentsFormatter {
        let isHourMinute = seconds >= 60
        let key = "\(locale.identifier)|\(isHourMinute ? "hm" : "s")" as NSString
        if let existing = formatterCache.object(forKey: key) {
            return existing
        }
        var cal = Calendar(identifier: .gregorian)
        cal.locale = locale
        let formatter = DateComponentsFormatter()
        formatter.calendar = cal
        formatter.allowedUnits = isHourMinute ? [.hour, .minute] : [.second]
        formatter.unitsStyle = .abbreviated
        formatterCache.setObject(formatter, forKey: key)
        return formatter
    }
}
