// 24 小时柱状分布与极坐标点阵雷达图表组件。

import SwiftUI

struct VolumeBadge: View {
    let avgDb: Double
    var body: some View {
        Label(L10n.format("平均音量 %@ dB", String(format: "%.1f", avgDb)),
              systemImage: avgDb < 80 ? "speaker.wave.2" : "exclamationmark.triangle")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(avgDb < 80 ? ListeningTheme.text : ListeningTheme.warning)
    }
}

struct HourlyBars: View {
    let hourly: [Int: Double]
    var height: CGFloat = 64
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            let data = (0..<24).map { (label: String(format: "%02d:00", $0), seconds: hourly[$0] ?? 0) }
            ListeningBars(data: data, height: height, showsLabels: false)
            HStack {
                Text("00:00")
                Spacer()
                Text("06:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("18:00")
                Spacer()
                Text("24:00")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(ListeningTheme.secondary)
            .accessibilityHidden(true)
        }
    }
}

/// 每个圆弧代表一小时，可点按查看对应时段。
struct HourlyRing: View {
    let hourly: [Int: Double]
    @State private var selectedHour: Int?
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let maxSec = max(hourly.values.max() ?? 1, 1)
        let peak = hourly.max(by: { $0.value < $1.value })
        let activeHour = selectedHour ?? peak?.key
        let activeValue = activeHour.map { hourly[$0] ?? 0 } ?? 0

        ZStack {
            ForEach(0..<24, id: \.self) { h in
                let frac = (hourly[h] ?? 0) / maxSec
                let isSelected = activeHour == h && activeValue > 0
                Circle()
                    .trim(from: CGFloat(h) / 24 + 0.003, to: CGFloat(h + 1) / 24 - 0.003)
                    .stroke(
                        ListeningTheme.accent.opacity(appeared || reduceMotion ? (0.14 + 0.86 * frac) : 0.08),
                        style: StrokeStyle(lineWidth: isSelected ? 19 : 15, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.78).delay(Double(h) * 0.012),
                               value: appeared)
                    .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.76), value: isSelected)
            }
            VStack(spacing: 3) {
                if let hour = activeHour, activeValue > 0 || selectedHour != nil {
                    Text(String(format: "%02d:00", hour))
                        .font(.headline.monospacedDigit())
                        .contentTransition(reduceMotion ? .identity : .numericText())
                    if selectedHour != nil {
                        Text(Fmt.hm(activeValue))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.accent)
                            .contentTransition(reduceMotion ? .identity : .numericText())
                    } else {
                        Text(L10n.text("最常听的时段"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                } else {
                    Text(L10n.text("暂无"))
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
        }
        .frame(width: 174, height: 174)
        .contentShape(Circle())
        .gesture(
            SpatialTapGesture().onEnded { value in
                let center = CGPoint(x: 87, y: 87)
                let dx = value.location.x - center.x
                let dy = value.location.y - center.y
                let dist = hypot(dx, dy)
                guard dist >= 32 else {
                    selectedHour = nil
                    return
                }
                var angle = atan2(dy, dx) + .pi / 2
                if angle < 0 { angle += 2 * .pi }
                let hour = min(23, max(0, Int((angle / (2 * .pi)) * 24)))
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.76)) {
                    selectedHour = selectedHour == hour ? nil : hour
                }
            }
        )
        .onAppear { appeared = true }
    }
}
