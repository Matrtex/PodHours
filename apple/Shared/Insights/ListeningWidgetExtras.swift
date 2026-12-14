// 扩展桌面小组件与表盘复杂功能专有视图（今日时间线圆表/柱图/列表、本月留声、自选耳机与背景样式）。

import ImageIO
import SwiftUI
import WidgetKit
#if canImport(UIKit)
import UIKit
#endif
#if os(watchOS)
import WatchKit
#endif

/// 从十六进制字符串安全解析小组件自选配色。
func widgetColorFromHex(_ raw: String) -> Color {
    let cleaned = raw.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var rgb: UInt64 = 0x1E3A5F
    Scanner(string: cleaned).scanHexInt64(&rgb)
    let r = Double((rgb >> 16) & 0xFF) / 255.0
    let g = Double((rgb >> 8) & 0xFF) / 255.0
    let b = Double(rgb & 0xFF) / 255.0
    return Color(red: r, green: g, blue: b)
}

/// 严格下采样加载 App Group 中的小组件照片，确保 Widget Extension 内存占用低于系统 30 MB 限制。
#if canImport(UIKit)
func loadDownsampledWidgetPhoto(maxPixelSize: CGFloat = 420) -> UIImage? {
    guard let data = ListeningSnapshot.loadWidgetPhotoData(),
          let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
    ]
    guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
    return UIImage(cgImage: cg)
}
#endif

/// 跨平台安全判断是否处于 iOS 中号桌面小组件尺寸（避免 watchOS 编译缺少 systemMedium）。
private func isMediumSystemWidget(_ family: WidgetFamily) -> Bool {
    #if os(iOS)
    return family == .systemMedium
    #else
    return false
    #endif
}

/// 今日时间线「圆表」小组件内容：24 小时环形表盘与累计时长。
struct WidgetTimelineRingContent: View {
    let title: String
    let durationText: String
    let hourly: [Double]
    let family: WidgetFamily
    let accent: Color

    var body: some View {
        let maxHour = max(60.0, hourly.max() ?? 60.0)
        let isMedium = isMediumSystemWidget(family)
        let ringSize: CGFloat = isMedium ? 96 : 86
        HStack(spacing: 12) {
            ZStack {
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let outerR = min(size.width, size.height) * 0.48
                    let innerR = outerR * 0.64
                    for hour in 0..<24 {
                        let angle = (CGFloat(hour) / 24.0) * 2 * CGFloat.pi - CGFloat.pi / 2
                        let val = hour < hourly.count ? hourly[hour] : 0
                        let ratio = CGFloat(min(1.0, val / maxHour))
                        let len = innerR + (outerR - innerR) * max(0.16, ratio)
                        var path = Path()
                        path.move(to: CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR))
                        path.addLine(to: CGPoint(x: center.x + cos(angle) * len, y: center.y + sin(angle) * len))
                        ctx.stroke(path, with: .color(val > 0 ? accent : accent.opacity(0.22)),
                                   style: StrokeStyle(lineWidth: val > 0 ? 3.2 : 1.8, lineCap: .round))
                    }
                }
                .frame(width: ringSize, height: ringSize)
                VStack(spacing: 1) {
                    Text(durationText)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("24h")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            if isMedium {
                VStack(alignment: .leading, spacing: 6) {
                    Label(title, systemImage: "clock.badge.checkmark")
                        .font(.caption.weight(.semibold))
                    Text(durationText)
                        .font(.title2.weight(.bold).monospacedDigit())
                    let activeHours = hourly.filter { $0 > 0 }.count
                    Text("\(activeHours) / 24 h")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 今日时间线「列表」小组件内容：展示当日最活跃的若干小时时段。
struct WidgetTimelineListContent: View {
    let title: String
    let durationText: String
    let hourly: [Double]
    let accent: Color
    let emptyText: String

    var body: some View {
        let topHours = hourly.enumerated()
            .filter { $0.element > 0 }
            .sorted { $0.element > $1.element }
            .prefix(4)
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label(title, systemImage: "list.bullet.rectangle")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                Text(durationText)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(accent)
            }
            if topHours.isEmpty {
                Spacer(minLength: 2)
                Text(emptyText).font(.caption2).foregroundStyle(.secondary)
                Spacer(minLength: 2)
            } else {
                ForEach(Array(topHours), id: \.offset) { hour, sec in
                    HStack {
                        Text(String(format: "%02d:00", hour))
                            .font(.caption2.weight(.semibold).monospacedDigit())
                        Spacer()
                        Text(widgetDurationString(sec))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// 「本月留声」中号横向小组件：月度总时长、活跃天数与每日竖条分布。
struct WidgetMonthOverviewContent: View {
    let title: String
    let summary: ListeningSnapshot?
    let language: String
    let accent: Color

    var body: some View {
        let monthSec = summary?.monthSeconds ?? 0
        let activeDays = summary?.monthActiveDays ?? 0
        let daily = summary?.monthDailySeconds ?? []
        let peak = max(60.0, daily.max() ?? 60.0)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: "calendar.badge.clock")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text(L10n.format("活跃 %lld 天", language: language, Int64(activeDays)))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Text(widgetDurationString(monthSec))
                .font(.title2.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if !daily.isEmpty {
                HStack(alignment: .bottom, spacing: 2) {
                    ForEach(Array(daily.enumerated()), id: \.offset) { _, sec in
                        Capsule()
                            .fill(sec > 0 ? accent : accent.opacity(0.20))
                            .frame(height: max(2, 26 * CGFloat(sec / peak)))
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 28, alignment: .bottom)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// 「自选耳机」小号与中号小组件：保留原色呈现耳机图标、今日时长与累计时长。
struct WidgetFeaturedDeviceContent: View {
    let title: String
    let summary: ListeningSnapshot?
    let date: Date
    let family: WidgetFamily
    let language: String
    let accent: Color

    private var featured: ListeningSnapshot.Headphone? {
        guard let list = summary?.headphones, !list.isEmpty else { return nil }
        let preferredID = ListeningSnapshot.loadFeaturedHeadphoneID()
        let fallbackID = summary?.featuredHeadphoneID ?? ""
        let targetID = !preferredID.isEmpty ? preferredID : fallbackID
        if !targetID.isEmpty, let matched = list.first(where: { $0.id == targetID }) {
            return matched
        }
        return list.max { $0.totalSeconds < $1.totalSeconds }
    }

    var body: some View {
        let device = featured
        let todaySec = (summary?.includesToday(date) == true ? device?.todaySeconds : 0) ?? 0
        let totalSec = device?.totalSeconds ?? 0
        let symbol = device?.iconName ?? "headphones"

        if isMediumSystemWidget(family) {
            HStack(spacing: 14) {
                fullColorBadge(symbol: symbol, size: 54)
                VStack(alignment: .leading, spacing: 5) {
                    Text(device?.name ?? title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.text("今日", language: language)).font(.caption2).foregroundStyle(.secondary)
                            Text(widgetDurationString(todaySec)).font(.headline.monospacedDigit())
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.text("累计", language: language)).font(.caption2).foregroundStyle(.secondary)
                            Text(widgetDurationString(totalSec)).font(.headline.monospacedDigit()).foregroundStyle(accent)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    fullColorBadge(symbol: symbol, size: 32)
                    Spacer()
                    Text(L10n.text("今日", language: language))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(device?.name ?? title)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                Text(widgetDurationString(todaySec))
                    .font(.title3.weight(.bold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("\(L10n.text("累计", language: language)) \(widgetDurationString(totalSec))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private func fullColorBadge(symbol: String, size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(LinearGradient(colors: [accent.opacity(0.32), accent.opacity(0.14)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            symbolImage(symbol: symbol, size: size)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func symbolImage(symbol: String, size: CGFloat) -> some View {
        #if os(iOS)
        if #available(iOS 18, *) {
            Image(systemName: symbol)
                .widgetAccentedRenderingMode(.fullColor)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(accent)
        } else {
            Image(systemName: symbol)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(accent)
        }
        #else
        Image(systemName: symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(accent)
        #endif
    }
}

/// 统一的小组件简短时长文本格式化。
func widgetDurationString(_ seconds: Double) -> String {
    let minutes = Int(max(0, seconds) / 60)
    if minutes >= 60 { return "\(minutes / 60)h \(minutes % 60)m" }
    return "\(minutes)m"
}

/// 读取 Apple Watch 当前电池百分比（仅 watchOS 端表盘概览附加显示）。
func watchBatteryLevelPercent() -> Int? {
    #if os(watchOS)
    let device = WKInterfaceDevice.current()
    device.isBatteryMonitoringEnabled = true
    let level = device.batteryLevel
    return level >= 0 ? Int((level * 100).rounded()) : nil
    #else
    return nil
    #endif
}
