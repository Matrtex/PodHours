import SwiftUI

/// 我的耳机柜状态标签（与 Web 端 1:1 保持一致）。
enum HeadphoneCabinetTag: String, CaseIterable, Identifiable, Codable {
    case none = ""
    case active = "active"
    case idle = "idle"
    case wish = "wish"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return L10n.text("未归档")
        case .active: return L10n.text("正在服役")
        case .idle: return L10n.text("吃灰收藏")
        case .wish: return L10n.text("梦想清单")
        }
    }

    var symbol: String {
        switch self {
        case .none: return "tray"
        case .active: return "checkmark.seal.fill"
        case .idle: return "archivebox.fill"
        case .wish: return "sparkles"
        }
    }
}

struct HeadphoneCabinetEntry: Codable, Equatable {
    var tag: HeadphoneCabinetTag
    var note: String
}

/// 跨平台耳机柜与设备横评状态管理（本地持久化至 UserDefaults）。
@MainActor
final class HeadphoneCabinetStore: ObservableObject {
    static let shared = HeadphoneCabinetStore()
    static let maxNoteLength = 120
    private static let storageKey = "preferences.headphoneCabinet"

    @Published private(set) var entries: [String: HeadphoneCabinetEntry] = [:]
    @Published private(set) var compareQueue: [HeadphoneCatalog.Product] = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode([String: HeadphoneCabinetEntry].self, from: data) {
            entries = decoded
        }
    }

    var archivedNames: Set<String> {
        Set(entries.keys)
    }

    func entry(for name: String) -> HeadphoneCabinetEntry {
        entries[name] ?? HeadphoneCabinetEntry(tag: .none, note: "")
    }

    func update(name: String, tag: HeadphoneCabinetTag? = nil, note: String? = nil) {
        var current = entry(for: name)
        if let tag { current.tag = tag }
        if let note { current.note = String(note.prefix(Self.maxNoteLength)) }
        if current.tag == .none && current.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            entries.removeValue(forKey: name)
        } else {
            entries[name] = current
        }
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    func isInCompare(_ product: HeadphoneCatalog.Product) -> Bool {
        compareQueue.contains { $0.name == product.name }
    }

    func toggleCompare(_ product: HeadphoneCatalog.Product) {
        if let idx = compareQueue.firstIndex(where: { $0.name == product.name }) {
            compareQueue.remove(at: idx)
        } else {
            if compareQueue.count >= 3 { compareQueue.removeFirst() }
            compareQueue.append(product)
        }
    }

    func clearCompare() {
        compareQueue.removeAll()
    }
}

/// 🎲 「今天戴哪副」耳机轮盘抽签弹窗（支持数据源与 6 大场景筛选 + 16 步减速翻牌揭晓）。
struct HeadphoneRouletteSheet: View {
    enum SourceScope: String, CaseIterable, Identifiable {
        case all, personal
        var id: String { rawValue }
        var title: String {
            self == .all ? L10n.text("全部设备目录") : L10n.text("我的收藏与耳机柜")
        }
    }

    enum ScenePreset: String, CaseIterable, Identifiable {
        case all, commute, focus, sport, sleep, hifi
        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return L10n.text("不限场景")
            case .commute: return L10n.text("通勤降噪")
            case .focus: return L10n.text("专注办公")
            case .sport: return L10n.text("运动户外")
            case .sleep: return L10n.text("睡前轻听")
            case .hifi: return L10n.text("居家 Hi-Fi")
            }
        }

        var allowedFormRawValues: Set<String>? {
            switch self {
            case .all: return nil
            case .commute: return ["inEar", "buds", "overEar"]
            case .focus: return ["overEar", "monitor", "onEar"]
            case .sport: return ["bone", "clip", "hook", "open"]
            case .sleep: return ["buds", "inEar", "open"]
            case .hifi: return ["speaker", "soundbar", "receiver", "monitor", "overEar"]
            }
        }
    }

    let favorites: Set<String>
    let onInspect: (HeadphoneCatalog.Product) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var cabinet = HeadphoneCabinetStore.shared
    @State private var scope: SourceScope = .all
    @State private var scene: ScenePreset = .all
    @State private var spinning = false
    @State private var picked: HeadphoneCatalog.Product?
    @State private var spinTask: Task<Void, Never>?

    private var filteredPool: [HeadphoneCatalog.Product] {
        let all = HeadphoneCatalog.products
        let personalSet = favorites.union(cabinet.archivedNames)
        let scoped = (scope == .personal) ? all.filter { personalSet.contains($0.name) } : all
        guard let allowed = scene.allowedFormRawValues else { return scoped }
        return scoped.filter { allowed.contains($0.form.rawValue) }
    }

    private var emptyPoolMessage: String? {
        guard filteredPool.isEmpty else { return nil }
        if scope == .personal && favorites.union(cabinet.archivedNames).isEmpty {
            return L10n.text("你的收藏与耳机柜目前为空，请先收藏设备或切换为「全部设备目录」。")
        }
        return L10n.format("当前范围与「%@」场景下暂无匹配设备，请调整筛选条件。", scene.title)
    }

    var body: some View {
        let pool = filteredPool
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 10) {
                    Picker(L10n.text("抽签范围"), selection: $scope) {
                        ForEach(SourceScope.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Picker(L10n.text("使用场景"), selection: $scene) {
                        ForEach(ScenePreset.allCases) { Text($0.title).tag($0) }
                    }
                    #if os(iOS)
                    .pickerStyle(.menu)
                    #endif
                }
                .padding(14)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                // 翻牌抽签舞台
                VStack(spacing: 12) {
                    if let emptyMessage = emptyPoolMessage {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 50))
                            .foregroundStyle(.secondary)
                            .frame(height: 124)
                        Text(L10n.text("暂无可抽签设备"))
                            .font(.title3.weight(.bold))
                        Text(emptyMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    } else if let picked {
                        if let photo = picked.photo, let img = photo.image(maxPixelSize: 320) {
                            Image(decorative: img, scale: 1)
                                .resizable()
                                .scaledToFit()
                                .frame(height: 124)
                        } else {
                            Image(systemName: picked.symbol)
                                .font(.system(size: 54))
                                .foregroundStyle(Color.accentColor)
                                .frame(height: 124)
                        }
                        Text(picked.name)
                            .font(.title3.weight(.bold))
                            .multilineTextAlignment(.center)
                        Text("\(picked.brand) · \(picked.form.title)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "die.face.5")
                            .font(.system(size: 54))
                            .foregroundStyle(Color.accentColor)
                            .frame(height: 124)
                        Text(L10n.text("准备就绪"))
                            .font(.title3.weight(.bold))
                        Text(L10n.text("选好范围与场景，转动抽签选一副今日佩戴的设备"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color.accentColor.opacity(spinning ? 0.55 : 0.22), lineWidth: 1.5)
                }

                HStack(spacing: 12) {
                    Button {
                        spin(pool: pool)
                    } label: {
                        Label(L10n.text(spinning ? "抽签中…" : "转动轮盘"), systemImage: "dice")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(spinning || pool.isEmpty)

                    if let picked, !spinning, !pool.isEmpty {
                        Button {
                            dismiss()
                            onInspect(picked)
                        } label: {
                            Label(L10n.text("查看详情"), systemImage: "info.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(20)
            .navigationTitle(L10n.text("今天戴哪副"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
            }
            .onDisappear { spinTask?.cancel() }
            .onChange(of: scope) { _ in resetPickIfOutOfPool() }
            .onChange(of: scene) { _ in resetPickIfOutOfPool() }
        }
        #if os(macOS)
        .frame(minWidth: 420, idealWidth: 480, minHeight: 460)
        #endif
    }

    private func resetPickIfOutOfPool() {
        spinTask?.cancel()
        spinning = false
        if let picked, !filteredPool.contains(where: { $0.id == picked.id }) {
            self.picked = nil
        }
    }

    private func spin(pool: [HeadphoneCatalog.Product]) {
        // 严格遵守用户所选范围与场景，池为空时不静默回退至全部设备。
        guard !pool.isEmpty else {
            picked = nil
            return
        }

        spinTask?.cancel()
        spinning = true
        spinTask = Task {
            for step in 0..<16 {
                guard !Task.isCancelled else { return }
                picked = pool.randomElement()
                let delayMs = 55 + step * 10
                try? await Task.sleep(for: .milliseconds(delayMs))
            }
            spinning = false
        }
    }
}

/// 多设备参数横评 Sheet（最多 3 款并排对比 6 大维度规格）。
struct HeadphoneCompareSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var cabinet = HeadphoneCabinetStore.shared

    private var useChinese: Bool { L10n.language.hasPrefix("zh") }

    var body: some View {
        NavigationStack {
            Group {
                if cabinet.compareQueue.count < 2 {
                    VStack(spacing: 10) {
                        Image(systemName: "square.split.2x1")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text(L10n.text("至少选择 2 款设备开始横评"))
                            .font(.headline)
                        Text(L10n.text("在设备详情页点击「加入横评」最多可添加 3 款设备并排对比。"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView([.vertical, .horizontal]) {
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(cabinet.compareQueue) { product in
                                compareColumn(product)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle(L10n.text("多设备参数横评"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
                if !cabinet.compareQueue.isEmpty {
                    ToolbarItem(placement: .destructiveAction) {
                        Button(L10n.text("清空")) { cabinet.clearCompare() }
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 580, idealWidth: 740, minHeight: 500)
        #endif
    }

    private func compareColumn(_ product: HeadphoneCatalog.Product) -> some View {
        let specRows = product.spec?.specs?.rows(useChinese: useChinese) ?? []
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                if let photo = product.photo, let img = photo.image(maxPixelSize: 220) {
                    Image(decorative: img, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 84)
                } else {
                    Image(systemName: product.symbol)
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                        .frame(height: 84)
                }
                Spacer()
            }
            Text(product.name).font(.headline).lineLimit(2)
            Text("\(product.brand) · \(product.form.title)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Divider()
            specRow("发布与定位", product.spec?.release ?? "—")
            if specRows.isEmpty {
                specRow("简介", product.spec?.summary(useChinese: useChinese) ?? "—")
            } else {
                ForEach(specRows, id: \.0) { row in
                    specRow(row.0, row.1)
                }
            }
            Button(role: .destructive) {
                cabinet.toggleCompare(product)
            } label: {
                Label(L10n.text("移出横评"), systemImage: "minus.circle")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .padding(.top, 4)
        }
        .padding(14)
        .frame(width: 230, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func specRow(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L10n.text(title)).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.caption).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 嵌入设备详情页的「我的耳机柜」状态、备注与「加入参数横评」操作区块。
struct HeadphoneCabinetEditorSection: View {
    let product: HeadphoneCatalog.Product
    @ObservedObject private var cabinet = HeadphoneCabinetStore.shared
    @State private var noteDraft = ""

    var body: some View {
        let entry = cabinet.entry(for: product.name)
        let inCompare = cabinet.isInCompare(product)
        Section(L10n.text("我的耳机柜与参数横评")) {
            Picker(L10n.text("归档状态"), selection: Binding(
                get: { entry.tag },
                set: { cabinet.update(name: product.name, tag: $0) }
            )) {
                ForEach(HeadphoneCabinetTag.allCases) { tag in
                    Label(tag.title, systemImage: tag.symbol).tag(tag)
                }
            }
            TextField(L10n.text("记录入手日期、耳套尺寸或个人听感备注…"), text: $noteDraft)
                .onAppear { noteDraft = String(entry.note.prefix(HeadphoneCabinetStore.maxNoteLength)) }
                .onChange(of: noteDraft) { next in
                    let clamped = String(next.prefix(HeadphoneCabinetStore.maxNoteLength))
                    if clamped != next { noteDraft = clamped }
                    cabinet.update(name: product.name, note: clamped)
                }
            HStack {
                Text(L10n.format("最多 %lld 个字符", Int64(HeadphoneCabinetStore.maxNoteLength)))
                    .font(.caption2)
                    .foregroundStyle(noteDraft.count >= HeadphoneCabinetStore.maxNoteLength ? .orange : .secondary)
                Spacer()
                Text("\(noteDraft.count)/\(HeadphoneCabinetStore.maxNoteLength)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(noteDraft.count >= HeadphoneCabinetStore.maxNoteLength ? .orange : .secondary)
            }
            Button {
                cabinet.toggleCompare(product)
            } label: {
                Label(
                    L10n.text(inCompare ? "已加入参数横评（点击移出）" : "加入参数横评（最多 3 款）"),
                    systemImage: inCompare ? "checkmark.circle.fill" : "plus.circle"
                )
            }
        }
    }
}
