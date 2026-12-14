// 统计页卡片自定义排序/隐藏配置视图与顶部「自选耳机」置顶卡片。

import SwiftUI

enum StatsSection: String, CaseIterable, Identifiable {
    case featured, milestones, trend, metrics, heatmap, hearingHealth, noiseReduction
    case calendar, rhythm, heatmapMatrix, volume, timeMachine, achievements, sources, records, persona

    var id: Self { self }

    var title: String {
        switch self {
        case .featured: return L10n.text("自选耳机置顶")
        case .milestones: return L10n.text("聆听里程碑")
        case .trend: return L10n.text("趋势图表")
        case .metrics: return L10n.text("核心指标")
        case .heatmap: return L10n.text("年度热力图")
        case .hearingHealth: return L10n.text("听力健康（8 周）")
        case .noiseReduction: return L10n.text("降噪与音量余量")
        case .calendar: return L10n.text("聆听日历")
        case .rhythm: return L10n.text("24 小时点阵时钟与节奏")
        case .heatmapMatrix: return L10n.text("周期热力矩阵")
        case .volume: return L10n.text("音量分布")
        case .timeMachine: return L10n.text("聆听时光机")
        case .achievements: return L10n.text("成就勋章墙")
        case .sources: return L10n.text("来源设备")
        case .records: return L10n.text("本期纪录")
        case .persona: return L10n.text("聆听画像")
        }
    }

    static func ordered(_ stored: String) -> [Self] {
        let items = stored.split(separator: ",").compactMap { Self(rawValue: String($0)) }
        return items + allCases.filter { !items.contains($0) }
    }
}

struct StatsLayoutView: View {
    @AppStorage("preferences.statsOrder") private var order = ""
    @AppStorage("preferences.statsHidden") private var hidden = ""

    var body: some View {
        List {
            Section {
                ForEach(StatsSection.ordered(order)) { section in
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
                    var items = StatsSection.ordered(order)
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
        .navigationTitle(L10n.text("整理统计卡片"))
        .toolbar(.visible, for: .navigationBar)
        .scrollContentBackground(.hidden)
        .background { ListeningTheme.background.ignoresSafeArea() }
        .toolbar { EditButton() }
    }
}

/// 统计页顶部「自选耳机」置顶卡片：展示自选耳机配图、今日与累计时长，支持更换并点击进入详情。
struct FeaturedHeadphoneCard: View {
    let devices: [DeviceStats]
    let anchor: Date
    let engine: StatsEngine
    let onSelect: (DeviceStats) -> Void

    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var portfolio = DevicePortfolioStore.shared

    var body: some View {
        if let target = resolvedDevice {
            let todayKey = engine.dayKey(anchor)
            let todaySeconds = target.library.dailyTotals[todayKey, default: 0]
            let totalSum = max(1.0, devices.reduce(0) { $0 + $1.totalSeconds })
            let appearance = preferences.appearance(target)
            let tint = appearance.color(for: "\(target.displayName) \(preferences.model(for: target) ?? target.model)")

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(L10n.text("自选耳机"), systemImage: "star.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                    Spacer()
                    if devices.count > 1 {
                        Menu {
                            ForEach(devices) { candidate in
                                Button {
                                    portfolio.featuredDeviceID = candidate.id
                                } label: {
                                    if candidate.id == target.id {
                                        Label(preferences.name(for: candidate), systemImage: "checkmark")
                                    } else {
                                        Text(preferences.name(for: candidate))
                                    }
                                }
                            }
                        } label: {
                            Label(L10n.text("更换"), systemImage: "arrow.left.arrow.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                    }
                }

                NavigationLink {
                    DeviceDetailView(device: target, total: totalSum, showReport: onSelect)
                } label: {
                    HStack(spacing: 14) {
                        HeadphoneIcon(
                            device: target,
                            model: preferences.model(for: target),
                            size: 42,
                            appearance: appearance
                        )
                        VStack(alignment: .leading, spacing: 4) {
                            Text(preferences.name(for: target))
                                .font(.headline)
                                .foregroundStyle(ListeningTheme.text)
                                .lineLimit(1)
                            HStack(spacing: 12) {
                                Label(L10n.format("今日 %@", Fmt.hm(todaySeconds)), systemImage: "sun.max")
                                Label(L10n.format("累计 %@", Fmt.hm(target.totalSeconds)), systemImage: "clock")
                            }
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(ListeningPressStyle())
            }
            .listeningTintedTile(tint, padding: 14, cornerRadius: 20)
        }
    }

    private var resolvedDevice: DeviceStats? {
        if !portfolio.featuredDeviceID.isEmpty,
           let matched = devices.first(where: { $0.id == portfolio.featuredDeviceID }) {
            return matched
        }
        return devices.max { $0.totalSeconds < $1.totalSeconds }
    }
}
