// Apple Watch 风格 3D 金属切面勋章绘制组件与可手势翻转检视台（兼容 iOS 16 / macOS 14 / visionOS 1）。

import SwiftUI

/// 奖章外廓几何类型。
enum BadgeMedalShapeKind: String, CaseIterable {
    case hexagon
    case shield
    case ring
    case octagon
    case crest
}

/// 奖章阳极氧化双色金属配色。
enum BadgeMedalPalette: String, CaseIterable {
    case gold, emerald, cobalt, crimson, amethyst, amber, glacier, rose, obsidian, mint

    var finishTitle: String {
        switch self {
        case .gold: return "香槟耀金"
        case .emerald: return "翡翠极光"
        case .cobalt: return "深海钴蓝"
        case .crimson: return "日落绯红"
        case .amethyst: return "极光紫晶"
        case .amber: return "熔岩琥珀"
        case .glacier: return "冰川钛青"
        case .rose: return "玫瑰铜金"
        case .obsidian: return "黑曜铂金"
        case .mint: return "薄荷银翠"
        }
    }

    var rimColors: [Color] {
        switch self {
        case .gold: return [rgb(255, 249, 220), rgb(246, 205, 98), rgb(168, 107, 20), rgb(251, 226, 147)]
        case .emerald: return [rgb(226, 255, 245), rgb(63, 230, 176), rgb(12, 104, 79), rgb(137, 248, 212)]
        case .cobalt: return [rgb(230, 242, 255), rgb(88, 168, 255), rgb(22, 69, 148), rgb(152, 203, 255)]
        case .crimson: return [rgb(255, 232, 236), rgb(255, 100, 127), rgb(154, 20, 50), rgb(255, 158, 176)]
        case .amethyst: return [rgb(245, 234, 255), rgb(180, 124, 255), rgb(82, 34, 156), rgb(213, 179, 255)]
        case .amber: return [rgb(255, 242, 219), rgb(255, 159, 67), rgb(166, 71, 8), rgb(255, 198, 133)]
        case .glacier: return [rgb(235, 252, 255), rgb(98, 220, 245), rgb(23, 108, 140), rgb(169, 236, 250)]
        case .rose: return [rgb(255, 240, 237), rgb(242, 149, 139), rgb(147, 62, 58), rgb(251, 196, 189)]
        case .obsidian: return [rgb(247, 249, 252), rgb(149, 165, 188), rgb(38, 49, 66), rgb(232, 202, 126)]
        case .mint: return [rgb(232, 255, 251), rgb(106, 232, 214), rgb(22, 117, 107), rgb(175, 245, 234)]
        }
    }

    var faceColors: [Color] {
        switch self {
        case .gold: return [rgb(242, 189, 70), rgb(156, 104, 22), rgb(58, 40, 10)]
        case .emerald: return [rgb(50, 212, 160), rgb(15, 115, 89), rgb(6, 45, 36)]
        case .cobalt: return [rgb(77, 155, 255), rgb(27, 80, 168), rgb(10, 29, 66)]
        case .crimson: return [rgb(255, 84, 117), rgb(166, 27, 60), rgb(58, 9, 23)]
        case .amethyst: return [rgb(164, 107, 255), rgb(91, 40, 173), rgb(30, 12, 60)]
        case .amber: return [rgb(255, 149, 56), rgb(181, 82, 14), rgb(59, 25, 5)]
        case .glacier: return [rgb(80, 209, 238), rgb(25, 115, 148), rgb(8, 40, 54)]
        case .rose: return [rgb(236, 139, 130), rgb(154, 67, 64), rgb(56, 20, 20)]
        case .obsidian: return [rgb(69, 84, 107), rgb(34, 44, 60), rgb(14, 19, 27)]
        case .mint: return [rgb(90, 219, 200), rgb(27, 122, 113), rgb(9, 46, 43)]
        }
    }

    var accentColor: Color { rimColors[1] }

    var emblemColors: [Color] {
        switch self {
        case .obsidian: return [rgb(255, 248, 223), rgb(233, 196, 106)]
        default: return [.white, rimColors[3]]
        }
    }

    private func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255.0, green: g / 255.0, blue: b / 255.0)
    }
}

/// 生成 5 种精工奖章外廓路径。
private struct MedalOutlineShape: Shape {
    let kind: BadgeMedalShapeKind
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: inset, dy: inset)
        let cx = box.midX
        let cy = box.midY
        let rx = box.width * 0.5
        let ry = box.height * 0.5

        switch kind {
        case .ring:
            // 用 64 顶点闭合路径替代 Path(ellipseIn:)，规避 iOS 26 SwiftUI 对带内边距椭圆 clipShape 的原点双重偏移问题。
            var path = Path()
            let segments = 64
            for idx in 0..<segments {
                let angle = CGFloat(idx) / CGFloat(segments) * (.pi * 2.0)
                let pt = CGPoint(x: cx + cos(angle) * rx, y: cy + sin(angle) * ry)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            return path
        case .crest:
            // 16 瓣微弧桂冠雕花外廓，同样采用显式极坐标顶点以杜绝椭圆偏移并丰富奖章轮廓层次。
            var path = Path()
            let steps = 96
            for idx in 0..<steps {
                let angle = CGFloat(idx) / CGFloat(steps) * (.pi * 2.0) - (.pi / 2.0)
                let wave = 0.945 + 0.055 * cos(angle * 16.0)
                let pt = CGPoint(x: cx + cos(angle) * rx * wave, y: cy + sin(angle) * ry * wave)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            return path
        case .hexagon:
            var path = Path()
            for idx in 0..<6 {
                let angle = CGFloat(idx) * (.pi / 3.0) - (.pi / 2.0)
                let pt = CGPoint(x: cx + cos(angle) * rx * 0.96, y: cy + sin(angle) * ry)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            return path
        case .octagon:
            var path = Path()
            for idx in 0..<8 {
                let angle = CGFloat(idx) * (.pi / 4.0) + (.pi / 8.0)
                let pt = CGPoint(x: cx + cos(angle) * rx, y: cy + sin(angle) * ry)
                if idx == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
            return path
        case .shield:
            var path = Path()
            path.move(to: CGPoint(x: cx, y: box.minY))
            path.addCurve(
                to: CGPoint(x: box.maxX, y: box.minY + box.height * 0.14),
                control1: CGPoint(x: cx + rx * 0.45, y: box.minY + box.height * 0.08),
                control2: CGPoint(x: box.maxX - rx * 0.16, y: box.minY + box.height * 0.09)
            )
            path.addLine(to: CGPoint(x: box.maxX, y: box.minY + box.height * 0.52))
            path.addCurve(
                to: CGPoint(x: cx, y: box.maxY),
                control1: CGPoint(x: box.maxX, y: box.minY + box.height * 0.78),
                control2: CGPoint(x: cx + rx * 0.48, y: box.maxY - box.height * 0.08)
            )
            path.addCurve(
                to: CGPoint(x: box.minX, y: box.minY + box.height * 0.52),
                control1: CGPoint(x: cx - rx * 0.48, y: box.maxY - box.height * 0.08),
                control2: CGPoint(x: box.minX, y: box.minY + box.height * 0.78)
            )
            path.addLine(to: CGPoint(x: box.minX, y: box.minY + box.height * 0.14))
            path.addCurve(
                to: CGPoint(x: cx, y: box.minY),
                control1: CGPoint(x: box.minX + rx * 0.16, y: box.minY + box.height * 0.09),
                control2: CGPoint(x: cx - rx * 0.45, y: box.minY + box.height * 0.08)
            )
            path.closeSubpath()
            return path
        }
    }
}

/// 单枚 Apple Watch 质感 3D 金属奖章视图。
struct BadgeMedalView: View {
    let badge: ListeningFunBadge
    var size: CGFloat = 68
    var specularShift: CGFloat = 0

    private static let lockedRim: [Color] = [
        Color(red: 0.49, green: 0.54, blue: 0.61),
        Color(red: 0.28, green: 0.32, blue: 0.38),
        Color(red: 0.12, green: 0.15, blue: 0.19),
        Color(red: 0.38, green: 0.43, blue: 0.50),
    ]
    private static let lockedFace: [Color] = [
        Color(red: 0.22, green: 0.26, blue: 0.32),
        Color(red: 0.14, green: 0.17, blue: 0.22),
        Color(red: 0.08, green: 0.10, blue: 0.14),
    ]

    var body: some View {
        let rim = badge.unlocked ? badge.palette.rimColors : Self.lockedRim
        let face = badge.unlocked ? badge.palette.faceColors : Self.lockedFace
        let emblem = badge.unlocked ? badge.palette.emblemColors : [Color.white.opacity(0.54), Color.gray.opacity(0.55)]
        let outerInset = size * 0.075
        let bevelInset = size * 0.13
        let innerInset = size * 0.185

        ZStack {
            // 未解锁外圈精细彩色进度环
            if !badge.unlocked {
                Circle()
                    .stroke(Color.primary.opacity(0.10), lineWidth: max(2, size * 0.028))
                Circle()
                    .trim(from: 0, to: max(0.03, min(1, badge.progress)))
                    .stroke(
                        badge.palette.accentColor.opacity(0.82),
                        style: StrokeStyle(lineWidth: max(2.2, size * 0.03), lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }

            // 1. 外切面金属倒角框
            MedalOutlineShape(kind: badge.shape, inset: outerInset)
                .fill(
                    LinearGradient(
                        colors: rim,
                        startPoint: UnitPoint(x: 0.12 + specularShift * 0.25, y: 0.05),
                        endPoint: UnitPoint(x: 0.88 + specularShift * 0.25, y: 0.95)
                    )
                )
                .overlay {
                    MedalOutlineShape(kind: badge.shape, inset: outerInset)
                        .stroke(Color.white.opacity(badge.unlocked ? 0.48 : 0.18), lineWidth: max(0.8, size * 0.01))
                }

            // 2. 内倒角反光斜面
            MedalOutlineShape(kind: badge.shape, inset: bevelInset)
                .fill(
                    LinearGradient(
                        colors: [rim[2], rim[0].opacity(0.85), rim[1]],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 3. 阳极氧化内凹珐琅盘面 + 太阳纹与表圈刻度/桂冠
            MedalOutlineShape(kind: badge.shape, inset: innerInset)
                .fill(
                    RadialGradient(
                        colors: face,
                        center: UnitPoint(x: 0.36 + specularShift * 0.18, y: 0.28),
                        startRadius: size * 0.03,
                        endRadius: size * 0.45
                    )
                )
                .overlay {
                    Canvas { ctx, canvasSize in
                        let c = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
                        let radius = min(canvasSize.width, canvasSize.height) * 0.36
                        var rays = Path()
                        for i in 0..<18 {
                            let angle = CGFloat(i) / 18.0 * .pi * 2.0
                            rays.move(to: c)
                            rays.addLine(to: CGPoint(x: c.x + cos(angle) * radius, y: c.y + sin(angle) * radius))
                        }
                        ctx.stroke(rays, with: .color(.white.opacity(badge.unlocked ? 0.13 : 0.05)), lineWidth: 0.7)

                        if badge.shape == .ring {
                            var ticks = Path()
                            for i in 0..<24 {
                                let angle = CGFloat(i) / 24.0 * .pi * 2.0
                                let r1 = min(canvasSize.width, canvasSize.height) * (i % 6 == 0 ? 0.345 : 0.36)
                                let r2 = min(canvasSize.width, canvasSize.height) * 0.395
                                ticks.move(to: CGPoint(x: c.x + cos(angle) * r1, y: c.y + sin(angle) * r1))
                                ticks.addLine(to: CGPoint(x: c.x + cos(angle) * r2, y: c.y + sin(angle) * r2))
                            }
                            ctx.stroke(ticks, with: .color(.white.opacity(badge.unlocked ? 0.45 : 0.18)), lineWidth: 0.9)
                        }
                    }
                    .clipShape(MedalOutlineShape(kind: badge.shape, inset: bevelInset))
                }
                .overlay {
                    // 上半弧镜面玻璃斜扫光
                    LinearGradient(
                        colors: [.white.opacity(badge.unlocked ? 0.36 : 0.12), .white.opacity(0.03), .clear],
                        startPoint: UnitPoint(x: 0.2 + specularShift * 0.3, y: 0),
                        endPoint: UnitPoint(x: 0.7, y: 0.65)
                    )
                    .clipShape(MedalOutlineShape(kind: badge.shape, inset: innerInset))
                }

            // 4. 立体冲压浮雕图标 + 底部精刻铭文
            VStack(spacing: max(1, size * 0.02)) {
                Image(systemName: badge.symbol)
                    .font(.system(size: size * 0.27, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: emblem, startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: .black.opacity(0.42), radius: 1.4, x: 0, y: 1.5)

                if !badge.stamp.isEmpty {
                    Text(badge.stamp)
                        .font(.system(size: max(6.5, size * 0.095), weight: .heavy, design: .rounded))
                        .tracking(0.5)
                        .foregroundStyle(emblem[0].opacity(badge.unlocked ? 0.92 : 0.56))
                }
            }
            .offset(y: size * 0.015)
        }
        .frame(width: size, height: size)
        .shadow(
            color: badge.unlocked ? badge.palette.accentColor.opacity(0.32) : Color.black.opacity(0.24),
            radius: badge.unlocked ? size * 0.11 : size * 0.05,
            y: size * 0.06
        )
    }
}

/// Apple Watch 同款可手势 360° 翻转查看背面刻字的奖章检视弹窗。
struct BadgeMedalInspectorSheet: View {
    let badge: ListeningFunBadge
    @Environment(\.dismiss) private var dismiss
    @State private var angle: Double = 0
    @State private var dragBase: Double = 0

    private var normalizedAngle: Double {
        let mod = angle.truncatingRemainder(dividingBy: 360)
        return mod < 0 ? mod + 360 : mod
    }

    private var showingBack: Bool {
        normalizedAngle > 90 && normalizedAngle < 270
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer(minLength: 6)

                ZStack {
                    if showingBack {
                        medalBackView
                            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    } else {
                        BadgeMedalView(
                            badge: badge,
                            size: 184,
                            specularShift: CGFloat(sin(angle * .pi / 180.0))
                        )
                    }
                }
                .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            angle = dragBase + Double(value.translation.width) * 1.15
                        }
                        .onEnded { _ in
                            let snapped = (angle / 180.0).rounded() * 180.0
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                                angle = snapped
                            }
                            dragBase = snapped
                        }
                )
                .onTapGesture {
                    let next = showingBack ? angle - 180 : angle + 180
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.74)) {
                        angle = next
                    }
                    dragBase = next
                }

                Text(L10n.text("左右拖动或轻点奖章可 3D 翻转查看背面刻字"))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Text(L10n.text(badge.category.title))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.primary.opacity(0.08), in: Capsule())
                        Text(L10n.text(badge.palette.finishTitle))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(badge.palette.accentColor.opacity(0.18), in: Capsule())
                        Text(L10n.text(badge.unlocked ? "已解锁" : "待解锁"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(badge.unlocked ? badge.palette.accentColor : .secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                (badge.unlocked ? badge.palette.accentColor : Color.secondary).opacity(0.15),
                                in: Capsule()
                            )
                    }

                    Text(L10n.text(badge.name))
                        .font(.title2.weight(.bold))

                    Text(L10n.text(badge.desc))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)

                    VStack(spacing: 6) {
                        HStack {
                            Text(badge.detail)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int((badge.progress * 100).rounded()))%")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(badge.palette.accentColor)
                        }
                        ProgressView(value: badge.progress)
                            .tint(badge.palette.accentColor)
                    }
                    .padding(.top, 4)
                    .padding(.horizontal, 20)
                }

                Spacer(minLength: 10)
            }
            .padding()
            .navigationTitle(L10n.text("勋章珍藏"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("完成")) { dismiss() }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }

    private var medalBackView: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.30, green: 0.35, blue: 0.43),
                            Color(red: 0.14, green: 0.17, blue: 0.22),
                            Color(red: 0.08, green: 0.10, blue: 0.14),
                        ],
                        center: .topLeading,
                        startRadius: 8,
                        endRadius: 110
                    )
                )
                .overlay {
                    Circle()
                        .strokeBorder(
                            LinearGradient(colors: badge.palette.rimColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 5
                        )
                }
                .overlay {
                    Circle()
                        .inset(by: 10)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                }

            VStack(spacing: 6) {
                Text("PODHOURS · AWARD")
                    .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(badge.palette.accentColor)
                Text(L10n.text(badge.name))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text(badge.detail)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.82))
                Text(L10n.text(badge.unlocked ? "已点亮珍藏" : "继续聆听解锁"))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.62))
            }
            .padding(22)
        }
        .frame(width: 170, height: 170)
        .shadow(color: badge.palette.accentColor.opacity(0.28), radius: 18, y: 8)
    }
}
