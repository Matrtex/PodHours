// 概览卡片自定义排序、隐藏配置与佩戴场景标签存储。

import PhotosUI
import SwiftUI
import UIKit

enum DailySection: String, CaseIterable, Identifiable {
    case liveWearing, overview, ring, timeline, week, devices, places, mood

    var id: Self { self }
    var title: String {
        switch self {
        case .liveWearing: return L10n.text("正在佩戴")
        case .overview: return L10n.text("今日概览")
        case .ring: return L10n.text("今日时长圆环")
        case .timeline: return L10n.text("24 小时分布")
        case .week: return L10n.text("本周预览")
        case .devices: return L10n.text("当日设备")
        case .places: return L10n.text("聆听地图")
        case .mood: return L10n.text("今日心情")
        }
    }

    static func ordered(_ stored: String) -> [Self] {
        let items = stored.split(separator: ",").compactMap { Self(rawValue: String($0)) }
        return items + allCases.filter { !items.contains($0) }
    }
}

struct DailyLayoutView: View {
    @AppStorage("preferences.dailyOrder") private var order = ""
    @AppStorage("preferences.dailyHidden") private var hidden = ""

    var body: some View {
        List {
            Section {
                ForEach(DailySection.ordered(order)) { section in
                    Toggle(section.title, isOn: Binding(
                        get: { !hidden.split(separator: ",").contains(Substring(section.rawValue)) },
                        set: { enabled in
                            var items = Set(hidden.split(separator: ",").map(String.init))
                            if enabled { items.remove(section.rawValue) } else { items.insert(section.rawValue) }
                            hidden = items.sorted().joined(separator: ",")
                        }
                    ))
                }
                .onMove { from, to in
                    var items = DailySection.ordered(order)
                    items.move(fromOffsets: from, toOffset: to)
                    order = items.map(\.rawValue).joined(separator: ",")
                }
            }
            Section {
                Button(L10n.text("恢复默认布局"), role: .destructive) {
                    order = ""
                    hidden = ""
                }
            }
        }
        .navigationTitle(L10n.text("整理概览"))
        .toolbar(.visible, for: .navigationBar)
        .scrollContentBackground(.hidden)
        .background { ListeningTheme.background.ignoresSafeArea() }
        .toolbar { EditButton() }
    }
}

final class SessionTagStore: ObservableObject {
    static let shared = SessionTagStore()
    static let presets: [(id: String, icon: String, label: String)] = [
        ("commute", "tram.fill", "通勤"),
        ("work", "briefcase.fill", "工作"),
        ("study", "book.fill", "学习"),
        ("sport", "figure.run", "运动"),
        ("sleep", "moon.zzz.fill", "睡前"),
        ("chill", "music.note.house.fill", "娱乐"),
    ]
    @Published private(set) var tags: [String: String] = [:]
    private let key = "listening.sessionTags.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            tags = decoded
        }
    }

    func tag(for sessionStart: Date) -> String? {
        tags[String(Int(sessionStart.timeIntervalSince1970))]
    }

    func setTag(_ tagID: String?, for sessionStart: Date) {
        let k = String(Int(sessionStart.timeIntervalSince1970))
        if let tagID { tags[k] = tagID } else { tags[k] = nil }
        if let data = try? JSONEncoder().encode(tags) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

struct DailyTimeline: View {
    let stats: DeviceStats
    var showsSessions = true
    @ObservedObject private var tagStore = SessionTagStore.shared
    @AppStorage("preferences.timelineStyle") private var style = TimelineStyle.bars
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum TimelineStyle: String, CaseIterable, Identifiable {
        case ring, bars, list
        var id: Self { self }

        var label: String {
            switch self {
            case .ring: return L10n.text("圆图")
            case .bars: return L10n.text("柱图")
            case .list: return L10n.text("列表")
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L10n.text("24 小时分布"), selection: $style) {
                ForEach(TimelineStyle.allCases) { Text($0.label).tag($0) }
            }
            .listeningSegmentedPicker()
            switch style {
            case .ring:
                HourlyRing(hourly: stats.library.hourlyTotals)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(L10n.text("24 小时分布"))
            case .bars:
                HourlyBars(hourly: stats.library.hourlyTotals, height: 66)
            case .list:
                ForEach(stats.library.hourlyTotals.keys.sorted(), id: \.self) { hour in
                    LabeledContent(String(format: "%02d:00", hour), value: Fmt.hm(stats.library.hourlyTotals[hour] ?? 0))
                        .font(.subheadline.monospacedDigit())
                }
                if stats.library.hourlyTotals.isEmpty { Text(L10n.text("暂无数据")).font(.footnote) }
            }
            if showsSessions {
                let sessions = stats.library.dailySessions.values.flatMap { $0 }.sorted { $0.start < $1.start }
                if !sessions.isEmpty { Text(L10n.text("每次佩戴")).font(.headline) }
                ForEach(Array(sessions.enumerated()), id: \.offset) { _, session in
                    let currentTag = tagStore.tag(for: session.start)
                    let preset = SessionTagStore.presets.first { $0.id == currentTag }
                    HStack(alignment: .center, spacing: 8) {
                        ListeningRecord(title: "\(Fmt.time(session.start)) – \(Fmt.time(session.end))",
                                        value: Fmt.hm(session.duration), detail: session.deviceName)
                        Menu {
                            ForEach(SessionTagStore.presets, id: \.id) { item in
                                Button {
                                    tagStore.setTag(currentTag == item.id ? nil : item.id, for: session.start)
                                } label: {
                                    Label(L10n.text(item.label), systemImage: item.icon)
                                }
                            }
                            if currentTag != nil {
                                Button(L10n.text("清除标签"), role: .destructive) {
                                    tagStore.setTag(nil, for: session.start)
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: preset?.icon ?? "tag")
                                Text(L10n.text(preset?.label ?? "标签"))
                            }
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(preset != nil ? ListeningTheme.accent : ListeningTheme.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .listeningGlassControl(tint: ListeningTheme.accent, selected: preset != nil, interactive: true)
                        }
                    }
                }
            }
        }
        .listeningPanel()
    }
}

struct SourceBreakdown: View {
    let values: [String: Double]

    var body: some View {
        if !values.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.text("来源设备")).font(.headline)
                ForEach(values.sorted { ($0.value, $0.key) > ($1.value, $1.key) }, id: \.key) { source in
                    LabeledContent(source.key, value: Fmt.hm(source.value)).font(.subheadline)
                }
            }
            .listeningPanel()
        }
    }
}

struct ProfileEditor: View {
    @AppStorage("preferences.nickname") private var nickname = ""
    @AppStorage("preferences.avatar") private var avatar = Data()
    @State private var selection: PhotosPickerItem?
    @State private var decodedAvatar: UIImage?
    @State private var photoError = false

    var body: some View {
        HStack(spacing: 14) {
            PhotosPicker(selection: $selection, matching: .images) {
                Group {
                    if let image = decodedAvatar {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable().scaledToFit().foregroundStyle(ListeningTheme.accent)
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(Circle())
            }
            .accessibilityLabel(L10n.text("更换头像"))
            VStack(alignment: .leading, spacing: 5) {
                TextField(L10n.text("昵称"), text: $nickname)
                    .font(.headline)
                    .listeningFrostInput(cornerRadius: 12)
                    .onChange(of: nickname) { value in
                        if value.count > 24 { nickname = String(value.prefix(24)) }
                    }
                if !avatar.isEmpty {
                    Button(L10n.text("恢复默认头像")) { avatar = Data(); selection = nil }
                        .font(.caption)
                }
            }
        }
        .listeningPanel()
        .task(id: avatar) {
            // 仅在头像字节变更时后台解码，避免输入昵称或界面刷新时在主线程重复解码
            guard !avatar.isEmpty else { decodedAvatar = nil; return }
            let raw = avatar
            let img: UIImage? = await Task.detached(priority: .userInitiated) {
                UIImage(data: raw)
            }.value
            if !Task.isCancelled {
                decodedAvatar = await img?.byPreparingForDisplay() ?? img
            }
        }
        .task(id: selection) {
            guard let selection else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self),
                      !Task.isCancelled else { return }
                let resized: Data? = await Task.detached(priority: .userInitiated) {
                    guard let image = UIImage(data: data) else { return nil }
                    let output = UIGraphicsImageRenderer(size: CGSize(width: 192, height: 192)).image { _ in
                        let scale = max(192 / image.size.width, 192 / image.size.height)
                        let width = image.size.width * scale
                        let height = image.size.height * scale
                        image.draw(in: CGRect(x: (192 - width) / 2, y: (192 - height) / 2, width: width, height: height))
                    }
                    return output.jpegData(compressionQuality: 0.84)
                }.value
                if let resized, !Task.isCancelled { avatar = resized }
            } catch {
                if !Task.isCancelled { photoError = true }
            }
        }
        .alert(L10n.text("无法读取图片"), isPresented: $photoError) { Button(L10n.text("关闭")) {} }
    }
}
