import CoreMotion
import SwiftUI

struct AuroraBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: reduceMotion)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            RadialGradient(colors: [.teal.opacity(0.43), .indigo.opacity(0.22), .clear],
                           center: UnitPoint(x: 0.76 + 0.18 * sin(phase / 7), y: 0.10),
                           startRadius: 12, endRadius: 450)
                .overlay(alignment: .topTrailing) {
                    Circle().strokeBorder(.mint.opacity(0.12), lineWidth: 1)
                        .frame(width: 180, height: 180)
                        .rotation3DEffect(.degrees(54), axis: (x: 1, y: 0, z: 0))
                        .rotationEffect(.degrees(-22 + 8 * sin(phase / 10)))
                        .padding(.top, 36)
                }
        }
    }
}

private final class WinterTilt: ObservableObject {
    @Published private(set) var horizontal = 0.0
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 0.10
        // 倾斜只用于移动屏幕内的雪球，不保存传感器记录。
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let value = motion?.gravity.x, let self else { return }
            horizontal = horizontal * 0.7 + value * 0.3
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        horizontal = 0
    }
}

struct WinterBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preferences.winterTilt") private var winterTilt = true
    @StateObject private var tilt = WinterTilt()

    private var tiltEnabled: Bool { winterTilt && !reduceMotion && scenePhase == .active }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.10, paused: reduceMotion || scenePhase != .active)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { graphics, size in
                for particle in 0..<44 {
                    let seed = Double(particle)
                    let x = size.width * (Double((particle * 107) % 457) / 457) + 11 * sin(phase / 3 + seed)
                    let y = (seed * 131 + phase * (10 + Double(particle % 8))).truncatingRemainder(dividingBy: size.height + 20)
                    let radius = CGFloat(1 + particle % 3)
                    graphics.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                                  with: .color(ListeningTheme.accent.opacity(0.25)))
                }
                for ball in 0..<4 {
                    let x = size.width * (0.14 + Double(ball) * 0.16 + tilt.horizontal * 0.12)
                    let diameter = CGFloat(7 + ball * 3)
                    graphics.fill(Path(ellipseIn: CGRect(x: x, y: size.height - 98 - diameter,
                                                         width: diameter, height: diameter)),
                                  with: .color(ListeningTheme.accent.opacity(0.26)))
                }
            }
            .overlay(alignment: .bottomTrailing) {
                HStack(spacing: 12) {
                    VStack(spacing: -2) {
                        ZStack {
                            Circle().fill(.white.opacity(0.9)).frame(width: 11, height: 11)
                            HStack(spacing: 2) {
                                Circle().fill(.gray).frame(width: 2, height: 2)
                                Circle().fill(.gray).frame(width: 2, height: 2)
                            }
                        }
                        Circle().fill(.white.opacity(0.75)).frame(width: 19, height: 19)
                    }
                    Image(systemName: "truck.box.fill")
                }
                .font(.title2)
                .foregroundStyle(ListeningTheme.accent.opacity(0.35))
                .padding(.trailing, 26)
                .padding(.bottom, 98)
            }
        }
        .task(id: tiltEnabled) {
            if tiltEnabled { tilt.start() } else { tilt.stop() }
        }
        .onDisappear { tilt.stop() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
