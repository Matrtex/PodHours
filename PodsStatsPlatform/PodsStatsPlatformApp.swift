import SwiftUI
import UniformTypeIdentifiers

@main
struct PodsStatsPlatformApp: App {
    @StateObject private var library = PlatformLibrary()
    @StateObject private var appLock = AppLock()
    @AppStorage(L10n.languageKey) private var language = L10n.language
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue

    init() {
        WinterPreferences.migrateIfNeeded()
    }

    var body: some Scene {
        WindowGroup("PodsStats") {
            let activeTheme = ThemeChoice(rawValue: themeRaw) ?? .system
            AppLockGate(lock: appLock) {
                PlatformWorkspace(library: library, language: $language)
                    .task { await library.restore() }
            }
            .environment(\.locale, Locale(identifier: language))
            .environment(\.layoutDirection, L10n.isRightToLeft(language) ? .rightToLeft : .leftToRight)
            .preferredColorScheme(activeTheme.scheme)
        }
        .defaultSize(width: 1060, height: 740)
    }
}

@MainActor
private final class PlatformLibrary: ObservableObject {
    struct ReportSource {
        let id = UUID()
        let stats: StatsEngine.Computed
        let anchor: Date

        init(samples: [RawSample], anchor: Date) {
            stats = StatsEngine().compute(samples: samples, countedGap: 60)
            self.anchor = anchor
        }
    }

    @Published private var imported: ReportSource?
    @Published private var health: ReportSource?
    @Published var showsImport = true
    @Published private(set) var busy = false
    @Published var error: String?
    private var restored = false

    var data: ReportSource? { showsImport ? imported : health }
    var hasImport: Bool { imported != nil }

    func restore() async {
        guard !restored, !busy else { return }
        restored = true
        await run {
            try await Task.detached(priority: .userInitiated) {
                try HealthExport.restore().map { ReportSource(samples: $0.samples, anchor: $0.date) }
            }.value
        } onSuccess: { result in
            imported = result
        }
    }

    func importFile(_ url: URL) async {
        await run {
            try await Task.detached(priority: .userInitiated) {
                let export = try HealthExport.read(url)
                let result = ReportSource(samples: export.samples, anchor: export.date)
                try export.save()
                return result
            }.value
        } onSuccess: { result in
            imported = result
            showsImport = true
        }
    }

    func clearImport() async {
        await run {
            try await Task.detached { try HealthExport.remove() }.value
        } onSuccess: { _ in
            imported = nil
            showsImport = health == nil
        }
    }

    #if os(visionOS)
    func readHealth() async {
        await run {
            let samples = try await HealthKitReader().fetch()
            guard !samples.isEmpty else { throw HealthExport.ImportError.empty }
            return await Task.detached(priority: .userInitiated) {
                ReportSource(samples: samples, anchor: Date())
            }.value
        } onSuccess: { result in
            health = result
            showsImport = false
        }
    }
    #endif

    private func run<Value>(_ operation: () async throws -> Value,
                            onSuccess: (Value) -> Void) async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            onSuccess(try await operation())
        } catch is CancellationError {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct PlatformWorkspace: View {
    @ObservedObject var library: PlatformLibrary
    @Binding var language: String
    @State private var selection: String? = ""
    @State private var isImporting = false
    @State private var confirmRemoval = false
    @State private var showsDirectory = false
    @State private var showsAudioOutput = false
    @State private var showsAppLock = false
    @State private var showsAppearancePopover = false
    @State private var showsLanguageSheet = false
    @State private var editingDevice: DeviceStats?
    @AppStorage("preferences.platformHeadphoneModels") private var savedModels = Data()

    private var overrides: [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: savedModels)) ?? [:]
    }

    private func product(for device: DeviceStats, override: String?) -> HeadphoneCatalog.Product? {
        if let override { return HeadphoneCatalog.product(for: override) }
        return HeadphoneCatalog.product(for: device.model) ?? HeadphoneCatalog.product(for: device.displayName)
    }

    var body: some View {
        let models = overrides
        NavigationSplitView {
            List(selection: $selection) {
                NavigationLink(value: "") {
                    Label(L10n.text("全部耳机"), systemImage: "chart.bar.xaxis")
                }
                if let devices = library.data?.stats.devices, !devices.isEmpty {
                    Section(L10n.text("设备")) {
                        ForEach(devices) { device in
                            NavigationLink(value: device.id) {
                                Label(device.displayName,
                                      systemImage: product(for: device, override: models[device.id])?.symbol ?? "headphones")
                                    .lineLimit(nil)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                }
            }
            .navigationTitle("PodsStats")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 176, ideal: 218, max: 290)
            #endif
        } detail: {
            Group {
                if let data = library.data {
                    let device = data.stats.devices.first { $0.id == selection } ?? data.stats.combined
                    PlatformReportView(device: device, anchor: data.anchor, modelOverride: models[device.id],
                                       product: product(for: device, override: models[device.id]))
                        .id(data.id)
                } else if library.busy {
                    ProgressView(L10n.text("正在读取健康数据…"))
                } else {
                    ContentUnavailableView {
                        Label(L10n.text("暂无耳机聆听记录"), systemImage: "headphones")
                    } description: {
                        EmptyView()
                    } actions: {
                        Button(L10n.text("导入健康 ZIP 或 XML")) { isImporting = true }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { showsAppLock = true } label: {
                        Label(L10n.text("应用锁"), systemImage: "lock.shield")
                    }
                    Button { showsAudioOutput = true } label: {
                        Label(L10n.text("当前音频输出"), systemImage: "speaker.wave.2")
                    }
                    Button { showsDirectory = true } label: {
                        Label(L10n.text("音频设备目录"), systemImage: "books.vertical")
                    }
                    Button { showsAppearancePopover = true } label: {
                        Label(L10n.text("主题"), systemImage: "paintpalette")
                            .labelStyle(.iconOnly)
                    }
                    .help(L10n.text("主题"))
                    .popover(isPresented: $showsAppearancePopover) {
                        PlatformAppearanceControl()
                    }
                    Button { showsLanguageSheet = true } label: {
                        Label(L10n.text("语言"), systemImage: "globe")
                            .labelStyle(.iconOnly)
                    }
                    .help(L10n.text("语言"))
                    .sheet(isPresented: $showsLanguageSheet) {
                        SearchableLanguagePickerView(selection: $language)
                            #if os(macOS)
                            .frame(minWidth: 360, minHeight: 420)
                            #endif
                    }
                    if let device = library.data?.stats.devices.first(where: { $0.id == selection }) {
                        Button { editingDevice = device } label: {
                            Label(L10n.text("校正型号"), systemImage: "slider.horizontal.3")
                        }
                    }
                    Button { isImporting = true } label: {
                        Label(L10n.text("导入健康 ZIP 或 XML"), systemImage: "square.and.arrow.down")
                    }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(library.busy)

                    #if os(visionOS)
                    Button { Task { await library.readHealth() } } label: {
                        Label(L10n.text("Apple 健康"), systemImage: "heart.text.square")
                    }
                    .disabled(library.busy)
                    if library.hasImport && !library.showsImport {
                        Button { library.showsImport = true } label: {
                            Label(L10n.text("已导入文件"), systemImage: "doc")
                        }
                        .disabled(library.busy)
                    }
                    #endif

                    if library.hasImport {
                        Button(role: .destructive) { confirmRemoval = true } label: {
                            Label(L10n.text("移除导入记录"), systemImage: "trash")
                        }
                        .disabled(library.busy)
                    }
                }
            }
        }
        .sheet(isPresented: $showsDirectory) { HeadphoneDirectoryView() }
        .sheet(isPresented: $showsAudioOutput) { AudioOutputView() }
        .sheet(isPresented: $showsAppLock) {
            NavigationStack {
                AppLockSettings()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.text("关闭")) { showsAppLock = false }
                        }
                    }
            }
            #if os(macOS)
            .frame(minWidth: 360, minHeight: 280)
            #endif
        }
        .sheet(item: $editingDevice) { device in
            HeadphoneDirectoryView(modelOverride: models[device.id]) { model in
                var updated = overrides
                updated[device.id] = model.isEmpty ? nil : model
                if let encoded = try? JSONEncoder().encode(updated) { savedModels = encoded }
                editingDevice = nil
            }
        }
        .onChange(of: library.data?.stats.devices.map(\.id)) { _, devices in
            if let selection, !selection.isEmpty, devices?.contains(selection) != true {
                self.selection = ""
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.zip, .xml], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                Task { await library.importFile(url) }
            case .failure(let error):
                library.error = error.localizedDescription
            }
        }
        .confirmationDialog(L10n.text("移除导入记录"), isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button(L10n.text("移除导入记录"), role: .destructive) { Task { await library.clearImport() } }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .alert(L10n.text("健康数据读取失败"), isPresented: Binding(
            get: { library.error != nil },
            set: { if !$0 { library.error = nil } }
        )) {
            Button(L10n.text("关闭")) { library.error = nil }
        } message: {
            Text(library.error ?? "")
        }
    }
}

private struct PlatformAppearanceControl: View {
    @AppStorage("preferences.theme") private var themeRaw = ThemeChoice.system.rawValue
    @AppStorage(WinterPreferences.snowfallKey) private var winterSnowfall = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.snowCapKey) private var winterSnowCap = WinterPreferences.defaultEnabled
    @State private var showsThemePicker = false

    private var activeTheme: ThemeChoice { ThemeChoice(rawValue: themeRaw) ?? .system }
    private var allWinterEnabled: Bool { winterSnowfall && winterFrost && winterSnowCap }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { showsThemePicker = true } label: {
                HStack(spacing: 10) {
                    let colors = activeTheme.previewColors
                    Circle()
                        .fill(LinearGradient(colors: [colors.0, colors.1],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 20, height: 20)
                    Text(activeTheme.title)
                    Spacer()
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

            Divider()

            HStack {
                Text(L10n.text("冬季特效")).font(.subheadline.weight(.semibold))
                Spacer()
                Button(L10n.text(allWinterEnabled ? "全部关闭" : "全部开启")) {
                    let enable = !allWinterEnabled
                    winterSnowfall = enable
                    winterFrost = enable
                    winterSnowCap = enable
                }
                .font(.caption)
            }

            Toggle(L10n.text("雪花飘落"), isOn: $winterSnowfall)
            Toggle(L10n.text("边缘结冰"), isOn: $winterFrost)
            Toggle(L10n.text("顶部积雪"), isOn: $winterSnowCap)
        }
        .padding(16)
        .frame(width: 260)
        .sheet(isPresented: $showsThemePicker) {
            SearchableThemePickerView(selection: Binding(
                get: { activeTheme },
                set: { themeRaw = $0.rawValue }
            ))
            #if os(macOS)
            .frame(minWidth: 360, minHeight: 440)
            #endif
        }
    }
}
