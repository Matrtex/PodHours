import SwiftUI

/// Shared formatting helpers, PodsStats style ("4298 h 31 min").
enum Fmt {
    static func hm(_ s: Double) -> String {
        let totalMinutes = Int((s / 60).rounded())
        let h = totalMinutes / 60
        let m = totalMinutes % 60
        if h > 0 { return "\(h) h \(m) min" }
        if m > 0 { return "\(m) min" }
        return "\(Int(s.rounded())) s"
    }

    static func date(_ d: Date) -> String { dateFmt.string(from: d) }

    static func time(_ d: Date) -> String { timeFmt.string(from: d) }

    static func dayKey(_ d: Date) -> String { keyFmt.string(from: d) }

    static func prettyDay(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let y = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]) else { return key }
        return "\(y)年\(m)月\(d)日"
    }

    static func prettyMonth(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 2, let y = Int(p[0]), let m = Int(p[1]) else { return key }
        return "\(y)年\(m)月"
    }

    static func symbol(for deviceName: String) -> String {
        let n = deviceName.lowercased()
        if n.contains("max") { return "airpodsmax" }
        if n.contains("pro") { return "airpodspro" }
        if n.contains("airpods") || n.contains("beats") { return "airpods" }
        if n.contains("earpods") { return "earbuds" }
        return "headphones"
    }

    static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy年M月d日"
        return f
    }()

    static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()

    static let keyFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let updatedFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm"
        return f
    }()
}

struct ContentView: View {
    @State private var devices: [DeviceStats] = []
    @State private var combined: DeviceStats? = nil
    @State private var loading = false
    @State private var hasLoaded = false
    @State private var errorText: String? = nil
    @State private var lastUpdated: Date? = nil
    @Environment(\.scenePhase) private var scenePhase

    private let reader = HealthKitReader()

    var body: some View {
        TabView {
            TodayView(combined: combined, devices: devices,
                      hasLoaded: hasLoaded,
                      errorText: errorText, lastUpdated: lastUpdated,
                      onRefresh: { await load() })
                .listeningTabBar()
                .tabItem { Label("今天", systemImage: "calendar") }
            StatsTabView(combined: combined, devices: devices,
                         onRefresh: { await load() })
                .listeningTabBar()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
            DevicesView(combined: combined, devices: devices,
                        onRefresh: { await load() })
                .tabItem { Label("设备", systemImage: "headphones") }
        }
        .tint(ListeningTheme.accent)
        .background { ListeningTheme.background.ignoresSafeArea() }
        .task { await load() }
        .onChange(of: scenePhase) { phase in
            if phase == .active && hasLoaded {
                Task { await load() }
            }
        }
    }

    private func load() async {
        if loading { return }
        loading = true
        defer { loading = false }
        do {
            let rows = try await reader.fetch()
            hasLoaded = true
            lastUpdated = Date()
            errorText = nil
            let result = StatsEngine().compute(samples: rows)
            devices = result.devices
            combined = rows.isEmpty ? nil : result.combined
        } catch {
            hasLoaded = true
            errorText = error.localizedDescription
        }
    }
}

struct VolumeBadge: View {
    let avgDb: Double
    var body: some View {
        Label("平均音量 \(String(format: "%.1f", avgDb)) dB",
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
            let data = (0..<24).map { (label: "\($0) 时", seconds: hourly[$0] ?? 0) }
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

/// 24-hour ring: one arc segment per hour, opacity by listening share.
struct HourlyRing: View {
    let hourly: [Int: Double]
    var body: some View {
        let maxSec = max(hourly.values.max() ?? 1, 1)
        let peak = hourly.max(by: { $0.value < $1.value })
        ZStack {
            ForEach(0..<24, id: \.self) { h in
                let frac = (hourly[h] ?? 0) / maxSec
                Circle()
                    .trim(from: CGFloat(h) / 24 + 0.002, to: CGFloat(h + 1) / 24 - 0.002)
                    .stroke(ListeningTheme.accent.opacity(0.12 + 0.88 * frac),
                            style: StrokeStyle(lineWidth: 15, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 2) {
                if let peak, peak.value > 0 {
                    Text("\(peak.key) 时").font(.headline)
                    Text("最常听的时段").font(.caption).foregroundStyle(ListeningTheme.secondary)
                } else {
                    Text("暂无").foregroundStyle(ListeningTheme.secondary)
                }
            }
        }
        .frame(width: 168, height: 168)
    }
}
