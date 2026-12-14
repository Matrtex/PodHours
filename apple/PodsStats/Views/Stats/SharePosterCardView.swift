// 分享海报多风格画布视图（含保留耳机原色的「收藏卡」与「文字海报」）。

import SwiftUI
import UIKit

enum ShareCardStyle: String, Identifiable, CaseIterable {
    case collector, textPoster, aurora, christmas, matrix, deviceCard, winterFrost, vinyl
    var id: Self { self }

    var title: String {
        switch self {
        case .collector: return L10n.text("收藏卡")
        case .textPoster: return L10n.text("文字海报")
        case .aurora: return L10n.text("暗夜极光")
        case .christmas: return L10n.text("圣诞夜")
        case .matrix: return L10n.text("LED 点阵")
        case .deviceCard: return L10n.text("设备档案")
        case .winterFrost: return L10n.text("冬日霜雪")
        case .vinyl: return L10n.text("黑胶唱片")
        }
    }

    var colors: [Color] {
        switch self {
        case .collector: return [Color(red: 0.96, green: 0.97, blue: 0.99), Color(red: 0.87, green: 0.91, blue: 0.96)]
        case .textPoster: return [Color(red: 0.08, green: 0.09, blue: 0.11), Color(red: 0.03, green: 0.04, blue: 0.06)]
        case .aurora: return [Color(red: 0.08, green: 0.22, blue: 0.38), Color(red: 0.06, green: 0.08, blue: 0.16)]
        case .christmas: return [Color(red: 0.03, green: 0.13, blue: 0.08), Color(red: 0.17, green: 0.04, blue: 0.07)]
        case .matrix: return [Color(red: 0.11, green: 0.13, blue: 0.24), Color(red: 0.04, green: 0.05, blue: 0.09)]
        case .deviceCard: return [ListeningTheme.accent.opacity(0.38), Color(red: 0.07, green: 0.09, blue: 0.14)]
        case .winterFrost: return [Color(red: 0.85, green: 0.92, blue: 0.98), Color(red: 0.65, green: 0.81, blue: 0.94)]
        case .vinyl: return [Color(red: 0.15, green: 0.13, blue: 0.10), Color(red: 0.05, green: 0.04, blue: 0.04)]
        }
    }

    var accent: Color {
        switch self {
        case .collector: return Color(red: 0.10, green: 0.48, blue: 0.42)
        case .textPoster: return Color(red: 0.95, green: 0.82, blue: 0.45)
        case .aurora: return Color(red: 0.48, green: 0.91, blue: 0.83)
        case .christmas: return Color(red: 0.97, green: 0.79, blue: 0.43)
        case .matrix: return Color(red: 0.72, green: 0.65, blue: 1.0)
        case .deviceCard: return ListeningTheme.accent
        case .winterFrost: return Color(red: 0.06, green: 0.36, blue: 0.66)
        case .vinyl: return Color(red: 0.94, green: 0.77, blue: 0.48)
        }
    }

    var textColor: Color {
        (self == .winterFrost || self == .collector) ? Color(red: 0.06, green: 0.12, blue: 0.18) : .white
    }
}

enum ShareCardRatio: String, CaseIterable, Identifiable {
    case square = "1:1", portrait = "3:4", story = "9:16"
    var id: Self { self }
    var height: CGFloat {
        switch self {
        case .square: return 380
        case .portrait: return 500
        case .story: return 650
        }
    }
}

enum ShareDateScope: String, CaseIterable, Identifiable {
    case current, today, week, month, all
    var id: Self { self }

    var title: String {
        switch self {
        case .current: return L10n.text("当前")
        case .today: return L10n.text("今日")
        case .week: return L10n.text("近 7 天")
        case .month: return L10n.text("近 30 天")
        case .all: return L10n.text("总共")
        }
    }
}

struct SharePosterCanvas: View {
    let report: DeviceStats
    let title: String
    let headline: String
    let personaTitle: String
    let rangeText: String
    let style: ShareCardStyle
    let ratio: ShareCardRatio
    let hidesDevice: Bool
    let includesPersona: Bool
    let language: String
    let devicePhoto: UIImage?

    var body: some View {
        let accent = style.accent
        let ink = style.textColor
        let muted = ink.opacity(0.70)
        let trendPoints: [GlowTrendChart.Point] = report.library.dailyTotals.keys.sorted().suffix(18).enumerated().map { idx, k in
            GlowTrendChart.Point(id: idx, label: String(k.suffix(5)), value: report.library.dailyTotals[k, default: 0])
        }

        ZStack {
            LinearGradient(colors: style.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            if style != .textPoster {
                RadialGradient(colors: [accent.opacity(style == .collector ? 0.16 : 0.35), .clear],
                               center: .topTrailing, startRadius: 10, endRadius: 240)
                RadialGradient(colors: [accent.opacity(style == .collector ? 0.10 : 0.18), .clear],
                               center: .bottomLeading, startRadius: 10, endRadius: 220)
            }
            decorativeBackdrop(accent: accent)

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder((style == .christmas ? accent : ink).opacity(style == .christmas ? 0.34 : 0.16), lineWidth: 1)
                .padding(14)

            if style == .collector {
                collectorLayout(accent: accent, ink: ink, muted: muted)
            } else if style == .textPoster {
                textPosterLayout(accent: accent, ink: ink, muted: muted)
            } else {
                standardLayout(accent: accent, ink: ink, muted: muted, trendPoints: trendPoints)
            }
        }
        .frame(width: 360, height: ratio.height, alignment: .leading)
    }

    @ViewBuilder
    private func decorativeBackdrop(accent: Color) -> some View {
        if style == .vinyl {
            Circle()
                .strokeBorder(accent.opacity(0.16), lineWidth: 1.5)
                .frame(width: 240, height: 240)
                .offset(x: 130, y: -150)
        } else if style == .matrix {
            StarHaloRing(tint: accent, highlight: .white, animated: false, size: 220)
                .opacity(0.55)
                .offset(x: 90, y: -80)
        } else if style == .christmas {
            RadialGradient(colors: [Color(red: 0.90, green: 0.18, blue: 0.24).opacity(0.32), .clear],
                           center: UnitPoint(x: 0.86, y: 0.16), startRadius: 8, endRadius: 230)
            RadialGradient(colors: [Color(red: 0.14, green: 0.62, blue: 0.36).opacity(0.28), .clear],
                           center: UnitPoint(x: 0.15, y: 0.85), startRadius: 8, endRadius: 240)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    ChristmasTreeOrnamentView(height: 112, showGifts: true, animated: false, interactive: false)
                        .opacity(0.92)
                        .padding(.trailing, 20)
                        .padding(.bottom, 18)
                }
            }
        }
    }

    /// 「收藏卡」：突出并完整保留耳机图片原始色彩，呈现典藏级硬件卡片质感。
    private func collectorLayout(accent: Color, ink: Color, muted: Color) -> some View {
        VStack(alignment: .center, spacing: ratio == .square ? 10 : 16) {
            HStack {
                Text("COLLECTOR EDITION")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
                Spacer()
                Text(headline)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(muted)
            }

            Spacer(minLength: 4)
            if !hidesDevice, let devicePhoto {
                Image(uiImage: devicePhoto)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 196, maxHeight: ratio == .square ? 112 : 184)
                    .shadow(color: Color.black.opacity(0.18), radius: 14, y: 8)
            } else {
                Image(systemName: "headphones")
                    .font(.system(size: ratio == .square ? 58 : 84, weight: .light))
                    .foregroundStyle(accent)
            }

            VStack(spacing: 4) {
                if !hidesDevice {
                    Text(title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                }
                Text(Fmt.hm(report.totalSeconds))
                    .font(.system(size: 36, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                if !rangeText.isEmpty {
                    Text(rangeText).font(.caption2).foregroundStyle(muted)
                }
            }

            Spacer(minLength: 4)
            HStack(spacing: 10) {
                statCard(L10n.text("佩戴次数", language: language), "\(report.sessionCount)", ink: ink, muted: muted)
                statCard(L10n.text("活跃天数", language: language), "\(report.activeDayCount)", ink: ink, muted: muted)
                statCard(L10n.text("平均音量", language: language), String(format: "%.1f dB", report.avgDb), ink: ink, muted: muted)
            }
            footerRow(muted: muted)
        }
        .padding(26)
    }

    /// 「文字海报」：纯排版杂志风大字海报，无多余干扰装饰。
    private func textPosterLayout(accent: Color, ink: Color, muted: Color) -> some View {
        VStack(alignment: .leading, spacing: ratio == .square ? 10 : 18) {
            Text(headline.uppercased())
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(2.2)
                .foregroundStyle(accent)

            Rectangle().fill(accent.opacity(0.65)).frame(width: 46, height: 2)

            if !hidesDevice {
                Text(title)
                    .font(.system(size: 26, weight: .heavy, design: .serif))
                    .foregroundStyle(ink)
                    .lineLimit(2)
            }

            Spacer(minLength: 6)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.text("累计聆听时长", language: language))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(muted)
                Text(Fmt.hm(report.totalSeconds))
                    .font(.system(size: ratio == .square ? 40 : 52, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(accent)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                if includesPersona {
                    Text("“\(personaTitle)”")
                        .font(.subheadline.italic())
                        .foregroundStyle(ink.opacity(0.88))
                }
            }

            Spacer(minLength: 6)
            VStack(alignment: .leading, spacing: 6) {
                Divider().overlay(ink.opacity(0.18))
                HStack {
                    Text("\(report.sessionCount) \(L10n.text("次佩戴", language: language))")
                    Spacer()
                    Text("\(report.activeDayCount) \(L10n.text("天活跃", language: language))")
                    Spacer()
                    Text(String(format: "%.1f dB", report.avgDb))
                }
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(ink.opacity(0.9))
                if !rangeText.isEmpty {
                    Text(rangeText).font(.caption2).foregroundStyle(muted)
                }
            }
            footerRow(muted: muted)
        }
        .padding(28)
    }

    private func standardLayout(accent: Color, ink: Color, muted: Color,
                                trendPoints: [GlowTrendChart.Point]) -> some View {
        VStack(alignment: .leading, spacing: ratio == .square ? 10 : 14) {
            HStack {
                Label("PodHours", systemImage: "headphones")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ink)
                Spacer()
                Text(headline)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(accent.opacity(0.18), in: Capsule())
            }

            if !hidesDevice {
                HStack(spacing: 12) {
                    if let devicePhoto {
                        Image(uiImage: devicePhoto)
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .padding(6)
                            .background(ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline).foregroundStyle(ink).lineLimit(1)
                        if !rangeText.isEmpty {
                            Text(rangeText).font(.caption2).foregroundStyle(muted)
                        }
                    }
                }
            } else if !rangeText.isEmpty {
                Text(rangeText).font(.caption).foregroundStyle(muted)
            }

            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.text("累计聆听时长", language: language))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(muted)
                MatrixDurationDisplay(
                    seconds: report.totalSeconds,
                    tint: ink,
                    accent: accent,
                    dotSize: ratio == .square ? 3.8 : 4.5,
                    usesMatrix: style == .matrix || style == .aurora
                )
                if includesPersona {
                    Text("✦ \(personaTitle)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                }
            }

            if trendPoints.count >= 2 && ratio != .square {
                GlowTrendChart(points: trendPoints, tint: accent, highlight: ink, height: 74)
            }

            Spacer(minLength: 4)
            HStack(spacing: 10) {
                statCard(L10n.text("佩戴次数", language: language), "\(report.sessionCount)", ink: ink, muted: muted)
                statCard(L10n.text("活跃天数", language: language), "\(report.activeDayCount)", ink: ink, muted: muted)
                statCard(L10n.text("平均音量", language: language), String(format: "%.1f dB", report.avgDb), ink: ink, muted: muted)
            }
            footerRow(muted: muted)
        }
        .padding(26)
    }

    private func footerRow(muted: Color) -> some View {
        HStack {
            Text("podhours.daipai.dev")
            Spacer()
            Text("On-Device Privacy")
        }
        .font(.caption2)
        .foregroundStyle(muted.opacity(0.8))
    }

    private func statCard(_ label: String, _ value: String, ink: Color, muted: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.subheadline.weight(.bold)).monospacedDigit().foregroundStyle(ink).lineLimit(1)
            Text(label).font(.caption2).foregroundStyle(muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
