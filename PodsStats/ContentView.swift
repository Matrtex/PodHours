import SwiftUI

/// Shared formatting helpers, PodsStats style ("4298 h 31 min").
enum Fmt {
    static func hm(_ s: Double) -> String {
        durationParts(s).map { "\($0.value) \($0.unit)" }.joined(separator: " ")
    }

    static func durationParts(_ seconds: Double) -> [(value: Int, unit: String)] {
        let minutes = Int((seconds / 60).rounded())
        if minutes >= 60 { return [(minutes / 60, "h"), (minutes % 60, "min")] }
        if minutes > 0 { return [(minutes, "min")] }
        return [(Int(seconds.rounded()), "s")]
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.year().month(.abbreviated).day().locale(L10n.locale))
    }

    static func time(_ d: Date) -> String { timeFmt.string(from: d) }

    static func dayKey(_ d: Date) -> String { keyFmt.string(from: d) }

    static func prettyDay(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let y = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m, day: d)) else { return key }
        return self.date(date)
    }

    static func prettyMonth(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 2, let y = Int(p[0]), let m = Int(p[1]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m)) else { return key }
        return date.formatted(.dateTime.year().month(.abbreviated).locale(L10n.locale))
    }

    static func symbol(for deviceName: String) -> String {
        let n = deviceName.lowercased()
        if n.contains("max") { return "airpodsmax" }
        if n.contains("pro") { return "airpodspro" }
        if n.contains("airpods") || n.contains("beats") { return "airpods" }
        if n.contains("earpods") { return "earbuds" }
        return "headphones"
    }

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

    static func updated(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(L10n.locale))
    }
}

struct ContentView: View {
    @State private var health: StatsEngine.Computed?
    @State private var imported: StatsEngine.Computed?
    @State private var backup: HealthExport?
    @State private var importing = false
    @State private var importError: String?
    @AppStorage("preferences.source") private var source = ReportSource.health
    @State private var selectedDevice = ""
    @State private var tab = 0
    @State private var loading = false
    @State private var hasLoaded = false
    @State private var errorText: String? = nil
    @State private var lastUpdated: Date? = nil
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var preferences: Preferences

    private let reader = HealthKitReader()

    private var data: StatsEngine.Computed? { source == .imported ? imported : health }

    var body: some View {
        let combined = data.flatMap { $0.combined.totalSeconds > 0 ? $0.combined : nil }
        let devices = data?.devices ?? []
        let anchor = source == .imported ? (backup?.date ?? Date()) : Date()
        TabView(selection: $tab) {
            TodayView(combined: combined, devices: devices,
                      hasLoaded: source == .imported || hasLoaded,
                      errorText: source == .health ? errorText : nil,
                      lastUpdated: source == .health ? lastUpdated : nil,
                      anchor: anchor, source: source, onRefresh: refresh)
                .listeningBarBackground(for: .tabBar)
                .tabItem { Label(L10n.text("今天"), systemImage: "calendar") }.tag(0)
            StatsTabView(combined: combined, devices: devices, anchor: anchor,
                         revision: source == .health ? lastUpdated : backup?.date, selectedID: $selectedDevice, onRefresh: refresh)
                .listeningBarBackground(for: .tabBar)
                .tabItem { Label(L10n.text("统计"), systemImage: "chart.bar.fill") }.tag(1)
            DevicesView(combined: combined, devices: devices, onRefresh: refresh) { device in
                selectedDevice = device.id
                tab = 1
            }
            .tabItem { Label(L10n.text("设备"), systemImage: "headphones") }.tag(2)
            NavigationStack {
                SettingsView(source: $source, combined: combined, backup: backup, importing: importing, importFile: startImport,
                             removeImport: removeImport, importError: importError)
                    .toolbar(.hidden, for: .navigationBar)
                    .listeningBarBackground(for: .tabBar)
            }
            .tabItem { Label(L10n.text("设置"), systemImage: "gearshape") }.tag(3)
        }
        .id("\(preferences.theme.rawValue)|\(preferences.language)")
        .tint(ListeningTheme.accent)
        .background { ListeningTheme.background.ignoresSafeArea() }
        .task {
            await restoreImport()
            if source == .health { await load() }
        }
        .onChange(of: source) { value in
            selectedDevice = ""
            if value == .health { Task { await load() } }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active && source == .health && hasLoaded {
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
            let result = await Task.detached(priority: .userInitiated) { StatsEngine().compute(samples: rows) }.value
            health = result
            lastUpdated = Date()
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
        hasLoaded = true
    }

    private func refresh() async {
        if source == .health { await load() }
    }

    private func restoreImport() async {
        do {
            let result = try await Task.detached {
                try HealthExport.restore().map { ($0, StatsEngine().compute(samples: $0.samples)) }
            }.value
            if let (export, data) = result {
                backup = export
                imported = data
            } else if source == .imported {
                source = .health
            }
        } catch {
            importError = error.localizedDescription
            if source == .imported { source = .health }
        }
    }

    private func startImport(_ url: URL) {
        guard !importing else { return }
        importing = true
        importError = nil
        Task {
            defer { importing = false }
            do {
                let (export, data) = try await Task.detached(priority: .userInitiated) {
                    let export = try HealthExport.read(url)
                    let data = StatsEngine().compute(samples: export.samples)
                    try export.save()
                    return (export, data)
                }.value
                backup = export
                imported = data
                selectedDevice = ""
                source = .imported
                tab = 1
            } catch {
                importError = error.localizedDescription
            }
        }
    }

    private func removeImport() {
        do {
            try HealthExport.remove()
            source = .health
            backup = nil
            imported = nil
            importError = nil
        } catch {
            importError = error.localizedDescription
        }
    }
}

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
                    Text(String(format: "%02d:00", peak.key)).font(.headline)
                    Text(L10n.text("最常听的时段")).font(.caption).foregroundStyle(ListeningTheme.secondary)
                } else {
                    Text(L10n.text("暂无")).foregroundStyle(ListeningTheme.secondary)
                }
            }
        }
        .frame(width: 168, height: 168)
    }
}
