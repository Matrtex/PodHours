import SwiftUI

// MARK: - LED 点阵像素数字展示（对应参考图「今日 19 min」炫酷点阵大时钟样式）

private enum DotMatrixFont {
    // 5x7 经典点阵字模，每个字符串 7 行，每行 5 列
    static let glyphs: [Character: [String]] = [
        "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
        "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "2": [".###.", "#...#", "....#", "..##.", ".#...", "#....", "#####"],
        "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
        "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
        ":": [".....", "..#..", "..#..", ".....", "..#..", "..#..", "....."],
    ]
}

struct MatrixDurationDisplay: View {
    let seconds: Double
    var tint: Color = ListeningTheme.text
    var accent: Color = ListeningTheme.accent
    var dotSize: CGFloat = 4.6
    var usesMatrix: Bool = true
    @Environment(\.dynamicTypeSize) private var typeSize

    private var hoursAndMinutes: (h: Int, m: Int) {
        let totalMinutes = Int((seconds / 60.0).rounded(.down))
        return (totalMinutes / 60, totalMinutes % 60)
    }

    var body: some View {
        let hm = hoursAndMinutes
        if !usesMatrix || typeSize.isAccessibilitySize {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if hm.h > 0 {
                    Text("\(hm.h)")
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                    Text(L10n.text("小时"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                }
                Text(hm.h > 0 ? String(format: "%02d", hm.m) : "\(hm.m)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                Text(L10n.text("分钟"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if hm.h > 0 {
                    DotMatrixNumberView(text: "\(hm.h)", dotSize: dotSize, tint: tint, glow: accent)
                    Text("h")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(ListeningTheme.secondary)
                }
                DotMatrixNumberView(text: hm.h > 0 ? String(format: "%02d", hm.m) : "\(hm.m)",
                                    dotSize: dotSize, tint: tint, glow: accent)
                Text("min")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(ListeningTheme.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Fmt.hm(seconds))
        }
    }
}

struct DotMatrixNumberView: View {
    let text: String
    var dotSize: CGFloat = 4.6
    var tint: Color = .white
    var glow: Color = ListeningTheme.accent

    var body: some View {
        let chars = Array(text)
        let spacing = dotSize * 0.42
        let step = dotSize + spacing
        let charWidth = step * 5
        let charGap = dotSize * 1.45
        let totalWidth = CGFloat(chars.count) * charWidth + CGFloat(max(0, chars.count - 1)) * charGap
        let totalHeight = step * 7

        Canvas { graphics, _ in
            var xCursor: CGFloat = 0
            var glowDots = Path()
            var mainDots = Path()
            let haloPad = dotSize * 0.28
            for ch in chars {
                let grid = DotMatrixFont.glyphs[ch] ?? []
                for (rowIdx, row) in grid.enumerated() {
                    for (colIdx, pixel) in row.enumerated() where pixel == "#" {
                        let cx = xCursor + CGFloat(colIdx) * step
                        let cy = CGFloat(rowIdx) * step
                        let rect = CGRect(x: cx, y: cy, width: dotSize, height: dotSize)
                        glowDots.addEllipse(in: rect.insetBy(dx: -haloPad, dy: -haloPad))
                        mainDots.addEllipse(in: rect)
                    }
                }
                xCursor += charWidth + charGap
            }
            // 同画布批处理柔和外晕与亮芯点阵，消除外层离屏阴影视效卡顿。
            graphics.fill(glowDots, with: .color(glow.opacity(0.24)))
            graphics.fill(mainDots, with: .color(tint))
        }
        .frame(width: max(10, totalWidth), height: totalHeight)
        .drawingGroup()
    }
}

// MARK: - 音频律动频谱波形条（低能耗 12fps，省电模式自动静止）

struct AudioSpectrumBars: View {
    var tint: Color = ListeningTheme.accent
    var highlight: Color = ListeningTheme.highlight
    var active: Bool = true
    var barCount: Int = 11
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @ObservedObject private var diagnostics = DiagnosticsLogger.shared

    private let baseProfile: [Double] = [0.25, 0.52, 0.85, 0.62, 0.96, 0.42, 0.78, 0.92, 0.48, 0.66, 0.30]

    var body: some View {
        let paused = !active || reduceMotion || minimalEffects || scenePhase != .active || diagnostics.shouldPauseDecorativeMotion
        TimelineView(.animation(minimumInterval: 1.0 / 6.0, paused: paused)) { context in
            let phase = paused ? 0.0 : context.date.timeIntervalSinceReferenceDate * 3.2
            Canvas { graphics, size in
                let barWidth: CGFloat = 3
                let gap: CGFloat = 3
                let step = barWidth + gap
                let totalW = CGFloat(barCount) * barWidth + CGFloat(max(0, barCount - 1)) * gap
                let startX = max(0, (size.width - totalW) * 0.5)
                let gradient = Gradient(colors: [highlight, tint])
                for index in 0..<barCount {
                    let base = baseProfile[index % baseProfile.count]
                    let dynamic = paused ? base : (0.24 + 0.76 * abs(sin(phase + Double(index) * 0.72)) * base)
                    let h = 6 + 34 * CGFloat(dynamic)
                    let x = startX + CGFloat(index) * step
                    let rect = CGRect(x: x, y: (size.height - h) * 0.5, width: barWidth, height: h)
                    graphics.opacity = 0.45 + 0.55 * dynamic
                    graphics.fill(
                        Path(roundedRect: rect, cornerRadius: barWidth * 0.5),
                        with: .linearGradient(gradient, startPoint: CGPoint(x: x, y: rect.minY), endPoint: CGPoint(x: x, y: rect.maxY))
                    )
                }
            }
            .frame(width: CGFloat(barCount) * 6, height: 42)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - 发光粒子星环（可作设备舞台光环或 24 小时雷达时钟盘）

struct StarHaloRing: View {
    var tint: Color = ListeningTheme.accent
    var highlight: Color = ListeningTheme.highlight
    var hourly: [Int: Double]? = nil
    var animated: Bool = true
    var size: CGFloat = 210
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false
    @ObservedObject private var diagnostics = DiagnosticsLogger.shared

    var body: some View {
        // 24 小时雷达时钟为静态分布图，无需开启周期定时器；仅粒子星环开启动画。
        let paused = hourly != nil || !animated || reduceMotion || minimalEffects || scenePhase != .active || diagnostics.shouldPauseDecorativeMotion
        TimelineView(.animation(minimumInterval: 1.0 / 10.0, paused: paused)) { context in
            let phase = paused ? 0.0 : context.date.timeIntervalSinceReferenceDate
            Canvas { graphics, canvasSize in
                let minDim = min(canvasSize.width, canvasSize.height)
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)

                if let hourly {
                    // 24 小时雷达点阵时钟模式（按画布尺寸自适应，避免外环裁切）
                    let radarBaseR = minDim * 0.31
                    let tierStep = minDim * 0.068
                    let peak = max(1.0, hourly.values.max() ?? 1.0)
                    var dimDots = Path()
                    var tintDots = Path()
                    var highlightDots = Path()
                    for hour in 0..<24 {
                        let frac = hourly[hour, default: 0] / peak
                        let angle = (Double(hour) / 24.0) * Double.pi * 2.0 - Double.pi / 2.0
                        let dots = 3
                        for tier in 0..<dots {
                            let radius = radarBaseR + CGFloat(tier) * tierStep
                            let px = center.x + CGFloat(cos(angle)) * radius
                            let py = center.y + CGFloat(sin(angle)) * radius
                            let lit = frac >= (Double(tier) / Double(dots))
                            let dotSize: CGFloat = lit ? (3.2 + CGFloat(frac) * 2.0) : 2.1
                            let rect = CGRect(x: px - dotSize / 2, y: py - dotSize / 2, width: dotSize, height: dotSize)
                            if !lit {
                                dimDots.addEllipse(in: rect)
                            } else if tier == 2 {
                                highlightDots.addEllipse(in: rect)
                            } else {
                                tintDots.addEllipse(in: rect)
                            }
                        }
                    }
                    graphics.fill(dimDots, with: .color(Color.secondary.opacity(0.22)))
                    graphics.fill(tintDots, with: .color(tint.opacity(0.72)))
                    graphics.fill(highlightDots, with: .color(highlight.opacity(0.85)))
                } else {
                    // 三层星辰粒子星环（合并成 4 个颜色批次提交，显著减少 Draw Call 开销）
                    let ringBaseR = minDim * 0.30
                    let wobbleAmp = minDim * 0.011
                    let rings: [(count: Int, rOffset: CGFloat, speed: Double, dotScale: CGFloat)] = [
                        (26, 0, 0.24, 0.019),
                        (20, minDim * 0.072, -0.16, 0.015),
                        (14, minDim * 0.142, 0.11, 0.011),
                    ]
                    var tintSoft = Path()
                    var tintBright = Path()
                    var highlightSoft = Path()
                    var highlightBright = Path()
                    for (rIdx, ring) in rings.enumerated() {
                        let dSize = max(1.8, minDim * ring.dotScale)
                        for idx in 0..<ring.count {
                            let angle = (Double(idx) / Double(ring.count)) * Double.pi * 2.0 + phase * ring.speed
                            let radius = ringBaseR + ring.rOffset + CGFloat(sin(phase * 1.6 + Double(idx))) * wobbleAmp
                            let px = center.x + CGFloat(cos(angle)) * radius
                            let py = center.y + CGFloat(sin(angle)) * radius
                            let twinkle = sin(phase * 2.4 + Double(idx) * 1.3 + Double(rIdx))
                            let rect = CGRect(x: px - dSize / 2, y: py - dSize / 2, width: dSize, height: dSize)
                            let isHighlight = idx % 3 == 0
                            if isHighlight {
                                if twinkle >= 0 { highlightBright.addEllipse(in: rect) }
                                else { highlightSoft.addEllipse(in: rect) }
                            } else {
                                if twinkle >= 0 { tintBright.addEllipse(in: rect) }
                                else { tintSoft.addEllipse(in: rect) }
                            }
                        }
                    }
                    graphics.fill(tintSoft, with: .color(tint.opacity(0.36)))
                    graphics.fill(tintBright, with: .color(tint.opacity(0.86)))
                    graphics.fill(highlightSoft, with: .color(highlight.opacity(0.40)))
                    graphics.fill(highlightBright, with: .color(highlight.opacity(0.92)))
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - 外发光平滑渐变折线图（参考图 3、4、5、6：柔和发光波浪曲线与渐隐底面积）

struct GlowTrendChart: View {
    struct Point: Identifiable, Equatable {
        let id: Int
        let label: String
        let value: Double
    }

    let points: [Point]
    var tint: Color = ListeningTheme.accent
    var highlight: Color = ListeningTheme.highlight
    var height: CGFloat = 110
    @AppStorage("preferences.minimalEffects") private var minimalEffects = false

    var body: some View {
        let peak = max(1.0, points.map(\.value).max() ?? 1.0)
        VStack(spacing: 6) {
            Canvas { graphics, size in
                let w = size.width
                let h = size.height
                guard w > 8, h > 8, points.count >= 2 else { return }
                let step = w / CGFloat(points.count - 1)
                let coords: [CGPoint] = points.enumerated().map { idx, pt in
                    let x = CGFloat(idx) * step
                    let y = h - max(4, CGFloat(pt.value / peak) * (h - 14)) - 4
                    return CGPoint(x: x, y: y)
                }

                let linePath = smoothPath(coords)
                let fillPath = smoothFillPath(coords, height: h)
                graphics.fill(
                    fillPath,
                    with: .linearGradient(
                        Gradient(colors: [tint.opacity(0.32), highlight.opacity(0.08), .clear]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: h)
                    )
                )

                if !minimalEffects {
                    graphics.stroke(
                        linePath,
                        with: .color(tint.opacity(0.16)),
                        style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
                    )
                    graphics.stroke(
                        linePath,
                        with: .color(tint.opacity(0.28)),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                    )
                }

                graphics.stroke(
                    linePath,
                    with: .linearGradient(
                        Gradient(colors: [highlight, tint]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: w, y: 0)
                    ),
                    style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
                )

                if let maxPt = coords.min(by: { $0.y < $1.y }) {
                    let halo = CGRect(x: maxPt.x - 6, y: maxPt.y - 6, width: 12, height: 12)
                    let dot = CGRect(x: maxPt.x - 3.5, y: maxPt.y - 3.5, width: 7, height: 7)
                    graphics.fill(Path(ellipseIn: halo), with: .color(tint.opacity(0.26)))
                    graphics.fill(Path(ellipseIn: dot), with: .color(.white))
                    graphics.stroke(Path(ellipseIn: dot), with: .color(tint), lineWidth: 2)
                }
            }
            .frame(height: height)
            .drawingGroup()

            if points.count >= 2 {
                HStack {
                    Text(points.first?.label ?? "")
                    Spacer()
                    if points.count >= 3 {
                        Text(points[points.count / 2].label)
                        Spacer()
                    }
                    Text(points.last?.label ?? "")
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .accessibilityHidden(true)
    }

    private func smoothFillPath(_ coords: [CGPoint], height: CGFloat) -> Path {
        var path = smoothPath(coords)
        if let last = coords.last, let first = coords.first {
            path.addLine(to: CGPoint(x: last.x, y: height))
            path.addLine(to: CGPoint(x: first.x, y: height))
            path.closeSubpath()
        }
        return path
    }

    private func smoothPath(_ coords: [CGPoint]) -> Path {
        var path = Path()
        guard let first = coords.first else { return path }
        path.move(to: first)
        for index in 1..<coords.count {
            let prev = coords[index - 1]
            let curr = coords[index]
            let midX = (prev.x + curr.x) / 2
            path.addCurve(to: curr,
                          control1: CGPoint(x: midX, y: prev.y),
                          control2: CGPoint(x: midX, y: curr.y))
        }
        return path
    }
}

// MARK: - 真实连接状态与标准 BLE 电量展示条（遵循横向/纵向切换偏好，绝不伪造数据）

struct LiveAudioBatteryPill: View {
    @ObservedObject private var monitor = AudioRouteBatteryMonitor.shared
    @EnvironmentObject private var preferences: Preferences

    var body: some View {
        if let deviceName = monitor.activeDeviceName {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: monitor.isBluetoothAudio ? "dot.radiowaves.left.and.right" : "cable.connector")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.mint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(deviceName)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Text(monitor.activePortSummary)
                            .font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                }
                Spacer(minLength: 8)
                if let battery = monitor.standardBatteryPercent {
                    batteryGauge(percent: battery)
                } else {
                    Text(L10n.text(monitor.isBluetoothAudio ? "已连接 · 电量可在系统“电池”小组件查看" : "已连接"))
                        .font(.caption2)
                        .foregroundStyle(ListeningTheme.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(ListeningTheme.surface.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(ListeningTheme.border.opacity(0.45), lineWidth: 0.8)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func batteryGauge(percent: Int) -> some View {
        let color: Color = percent <= 20 ? ListeningTheme.rose : ListeningTheme.mint
        if preferences.batteryStyle == .horizontal {
            HStack(spacing: 6) {
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(color.opacity(0.75), lineWidth: 1.2)
                        .frame(width: 24, height: 12)
                    RoundedRectangle(cornerRadius: 1.8)
                        .fill(color)
                        .frame(width: max(2, 20 * CGFloat(percent) / 100.0), height: 8)
                        .padding(.leading, 2)
                }
                Text("\(percent)%")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
            }
        } else {
            VStack(spacing: 2) {
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(color.opacity(0.75), lineWidth: 1.2)
                        .frame(width: 12, height: 22)
                    RoundedRectangle(cornerRadius: 1.8)
                        .fill(color)
                        .frame(width: 8, height: max(2, 18 * CGFloat(percent) / 100.0))
                        .padding(.bottom, 2)
                }
                Text("\(percent)%")
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
            }
        }
    }
}
