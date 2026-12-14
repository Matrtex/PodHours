// 全新「耳机概览」视图：总佩戴概览、按日/按月多耳机堆叠分布图、6 币种耳机总价值与听力健康。

import SwiftUI

struct DeviceOverviewView: View {
    let combined: DeviceStats
    let devices: [DeviceStats]
    let anchor: Date
    let rangeTitle: String
    let showReport: (DeviceStats) -> Void

    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var portfolio = DevicePortfolioStore.shared
    @State private var chartGranularity: Granularity = .day
    @State private var selectedSlotKey: String?
    @State private var editingPriceDevice: DeviceStats?

    private let engine = StatsEngine()

    private enum Granularity: String, CaseIterable, Identifiable {
        case day, month
        var id: Self { self }
        var title: String { L10n.text(self == .day ? "按日" : "按月") }
    }

    private struct StackedBarSlot: Identifiable {
        let key: String
        let label: String
        let segments: [(deviceID: String, name: String, seconds: Double, color: Color)]
        var id: String { key }
        var total: Double { segments.reduce(0) { $0 + $1.seconds } }
    }

    private static let seriesPalette: [Color] = [
        ListeningTheme.mint,
        ListeningTheme.blue,
        ListeningTheme.rose,
        ListeningTheme.amber,
        Color(red: 0.64, green: 0.50, blue: 0.96),
        Color(red: 0.25, green: 0.78, blue: 0.85)
    ]

    var body: some View {
        let activeDevices = devices.sorted { $0.totalSeconds > $1.totalSeconds }
        let totalSum = max(1.0, activeDevices.reduce(0) { $0 + $1.totalSeconds })
        let topDevice = activeDevices.first
        let colorMap = deviceColorMap(for: activeDevices)

        VStack(alignment: .leading, spacing: 16) {
            overviewHeroCard(totalSeconds: combined.totalSeconds, topDevice: topDevice,
                             activeDevices: activeDevices, totalSum: totalSum, colorMap: colorMap)
            stackedDistributionCard(devices: activeDevices, colorMap: colorMap)
            totalValueCard(devices: activeDevices)
            HearingHealthPanel(lifetime: combined, anchor: anchor, engine: engine)
        }
        .sheet(item: $editingPriceDevice) { target in
            DevicePriceEditorSheet(
                device: target,
                displayName: preferences.name(for: target),
                modelName: preferences.model(for: target) ?? target.model
            )
        }
    }

    private func overviewHeroCard(totalSeconds: Double, topDevice: DeviceStats?,
                                  activeDevices: [DeviceStats], totalSum: Double,
                                  colorMap: [String: Color]) -> some View {
        let variant = portfolio.overviewCharacterVariant % 2
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.format("耳机概览 · %@", rangeTitle))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.mint)
                    Text(Fmt.hm(totalSeconds))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit())
                    if let topDevice {
                        Text(L10n.format("佩戴最久 · %@", preferences.name(for: topDevice)))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                // 两款可切换的人物/声学装饰徽章
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                        portfolio.overviewCharacterVariant = (variant + 1) % 2
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: variant == 0 ? "figure.mind.and.body" : "person.wave.2.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(variant == 0 ? ListeningTheme.mint : ListeningTheme.rose)
                            .frame(width: 54, height: 54)
                            .background(
                                (variant == 0 ? ListeningTheme.mint : ListeningTheme.rose).opacity(0.16),
                                in: Circle()
                            )
                        Text(L10n.text(variant == 0 ? "静听者" : "声浪客"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                }
                .buttonStyle(ListeningPressStyle())
                .accessibilityLabel(L10n.text("切换概览人物装饰"))
            }

            if !activeDevices.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(activeDevices.prefix(6)) { device in
                        let share = device.totalSeconds / totalSum
                        let tint = colorMap[device.id] ?? ListeningTheme.accent
                        NavigationLink {
                            DeviceDetailView(device: device, total: totalSum, showReport: showReport)
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(tint)
                                    .frame(width: 8, height: 8)
                                Text(preferences.name(for: device))
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(ListeningTheme.text)
                                    .lineLimit(1)
                                if portfolio.isRetired(device.id) {
                                    Text(L10n.text("退役"))
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(ListeningTheme.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(ListeningTheme.border.opacity(0.25), in: Capsule())
                                }
                                Spacer()
                                Text(Fmt.hm(device.totalSeconds))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(ListeningTheme.secondary)
                                Text(share, format: .percent.precision(.fractionLength(0)))
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(tint)
                                    .frame(width: 38, alignment: .trailing)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .listeningSummaryPanel(ListeningTheme.mint, highlight: ListeningTheme.blue, snowVariant: .rightDrift)
    }

    private func stackedDistributionCard(devices: [DeviceStats], colorMap: [String: Color]) -> some View {
        let slots = buildStackedSlots(devices: devices, colorMap: colorMap)
        let peak = max(60.0, slots.map(\.total).max() ?? 3600)
        let activeSlot = slots.first { $0.key == selectedSlotKey } ?? slots.last

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("佩戴分布图"), systemImage: "chart.bar.doc.horizontal")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.blue)
                Spacer()
                Picker(L10n.text("周期粒度"), selection: $chartGranularity) {
                    ForEach(Granularity.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 128)
                .onChange(of: chartGranularity) { _ in selectedSlotKey = nil }
            }

            // 耳机彩色图例
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(devices.prefix(6)) { device in
                        HStack(spacing: 5) {
                            Circle()
                                .fill(colorMap[device.id] ?? ListeningTheme.accent)
                                .frame(width: 8, height: 8)
                            Text(preferences.name(for: device))
                                .font(.caption2)
                                .foregroundStyle(ListeningTheme.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(slots) { slot in
                        let isSelected = activeSlot?.key == slot.key
                        let totalH = max(slot.total > 0 ? 6 : 2, 110 * CGFloat(slot.total / peak))
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            selectedSlotKey = slot.key
                        } label: {
                            VStack(spacing: 5) {
                                VStack(spacing: 0) {
                                    if slot.segments.isEmpty {
                                        Capsule().fill(ListeningTheme.border.opacity(0.24)).frame(width: 18, height: 3)
                                    } else {
                                        ForEach(Array(slot.segments.enumerated()), id: \.offset) { _, seg in
                                            let segH = max(2, totalH * CGFloat(seg.seconds / max(1, slot.total)))
                                            Rectangle()
                                                .fill(seg.color)
                                                .frame(width: 18, height: segH)
                                        }
                                    }
                                }
                                .clipShape(Capsule())
                                .frame(height: 112, alignment: .bottom)
                                .overlay {
                                    if isSelected {
                                        Capsule()
                                            .strokeBorder(ListeningTheme.text.opacity(0.75), lineWidth: 1.2)
                                            .frame(width: 22, height: 114)
                                    }
                                }
                                Text(slot.label)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(isSelected ? ListeningTheme.blue : ListeningTheme.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            if let slot = activeSlot {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(chartGranularity == .day ? Fmt.prettyDay(slot.key) : Fmt.prettyMonth(slot.key))
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text(Fmt.hm(slot.total))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(ListeningTheme.blue)
                    }
                    if slot.segments.isEmpty {
                        Text(L10n.text("该时段暂无佩戴记录"))
                            .font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary)
                    } else {
                        ForEach(Array(slot.segments.enumerated()), id: \.offset) { _, seg in
                            HStack(spacing: 6) {
                                Circle().fill(seg.color).frame(width: 7, height: 7)
                                Text(seg.name).font(.caption2).lineLimit(1)
                                Spacer()
                                Text(Fmt.hm(seg.seconds)).font(.caption2.monospacedDigit()).foregroundStyle(ListeningTheme.secondary)
                            }
                        }
                    }
                }
                .padding(10)
                .background(ListeningTheme.surface.opacity(0.45), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .listeningPanel()
    }

    private func totalValueCard(devices: [DeviceStats]) -> some View {
        let totals = portfolio.currencyTotals(for: devices.map(\.id))
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.text("耳机总价值"), systemImage: "banknote")
                    .listeningSectionHeading()
                    .foregroundStyle(ListeningTheme.amber)
                Spacer()
                Text(L10n.text("6 种币种独立汇总"))
                    .font(.caption2)
                    .foregroundStyle(ListeningTheme.secondary)
            }

            if totals.isEmpty {
                Text(L10n.text("尚未填写耳机价格。点按下方耳机可查阅参考售价或手动录入购入价，按人民币、美元、欧元、日元、加元与新加坡元分别汇总。"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 10)], spacing: 10) {
                    ForEach(totals, id: \.currency) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.currency.rawValue)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(ListeningTheme.amber)
                            Text(item.currency.formatted(item.total))
                                .font(.headline.monospacedDigit())
                            Text(L10n.format("%lld 副设备", Int64(item.count)))
                                .font(.caption2)
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(ListeningTheme.amber.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }

            Divider()
            ForEach(devices.prefix(8)) { device in
                let existing = portfolio.price(for: device.id)
                let refPrice = DevicePortfolioStore.referencePriceCNY(for: preferences.model(for: device) ?? device.displayName)
                Button {
                    editingPriceDevice = device
                } label: {
                    HStack(spacing: 10) {
                        Text(preferences.name(for: device))
                            .font(.subheadline)
                            .foregroundStyle(ListeningTheme.text)
                            .lineLimit(1)
                        Spacer()
                        if let existing {
                            Text(existing.currency.formatted(existing.amount))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(ListeningTheme.amber)
                        } else if let refPrice {
                            Text(L10n.format("参考 ¥%lld", Int64(refPrice)))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(ListeningTheme.secondary)
                        } else {
                            Text(L10n.text("填写价格"))
                                .font(.caption)
                                .foregroundStyle(ListeningTheme.accent)
                        }
                        Image(systemName: "pencil")
                            .font(.caption2)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .padding(.vertical, 3)
                }
                .buttonStyle(.plain)
            }
        }
        .listeningPanel()
    }

    private func deviceColorMap(for devices: [DeviceStats]) -> [String: Color] {
        var result: [String: Color] = [:]
        for (idx, device) in devices.enumerated() {
            result[device.id] = Self.seriesPalette[idx % Self.seriesPalette.count]
        }
        return result
    }

    private func buildStackedSlots(devices: [DeviceStats], colorMap: [String: Color]) -> [StackedBarSlot] {
        let cal = engine.calendar
        let topList = Array(devices.prefix(6))
        if chartGranularity == .day {
            let today = cal.startOfDay(for: anchor)
            return (-13...0).compactMap { offset -> StackedBarSlot? in
                guard let date = cal.date(byAdding: .day, value: offset, to: today) else { return nil }
                let key = engine.dayKey(date)
                let label = "\(cal.component(.day, from: date))"
                let segments = topList.compactMap { dev -> (String, String, Double, Color)? in
                    let sec = dev.library.dailyTotals[key, default: 0]
                    guard sec > 0 else { return nil }
                    return (dev.id, preferences.name(for: dev), sec, colorMap[dev.id] ?? ListeningTheme.accent)
                }
                return StackedBarSlot(key: key, label: label, segments: segments)
            }
        } else {
            let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: anchor)) ?? anchor
            return (-11...0).compactMap { offset -> StackedBarSlot? in
                guard let date = cal.date(byAdding: .month, value: offset, to: monthStart) else { return nil }
                let comps = cal.dateComponents([.year, .month], from: date)
                let key = String(format: "%04d-%02d", comps.year ?? 2026, comps.month ?? 1)
                let label = "\(comps.month ?? 1)月"
                let segments = topList.compactMap { dev -> (String, String, Double, Color)? in
                    let sec = dev.monthly.first { $0.month == key }?.seconds ?? 0
                    guard sec > 0 else { return nil }
                    return (dev.id, preferences.name(for: dev), sec, colorMap[dev.id] ?? ListeningTheme.accent)
                }
                return StackedBarSlot(key: key, label: label, segments: segments)
            }
        }
    }
}

/// 耳机价格编辑与参考售价快捷填入弹窗。
struct DevicePriceEditorSheet: View {
    let device: DeviceStats
    let displayName: String
    let modelName: String
    @ObservedObject private var portfolio = DevicePortfolioStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var amountText: String = ""
    @State private var currency: DeviceCurrency = .cny

    var body: some View {
        let referenceCNY = DevicePortfolioStore.referencePriceCNY(for: "\(modelName) \(displayName)")
        NavigationStack {
            Form {
                Section(displayName) {
                    Picker(L10n.text("币种"), selection: $currency) {
                        ForEach(DeviceCurrency.allCases) { Text($0.title).tag($0) }
                    }
                    HStack {
                        Text(currency.symbol).foregroundStyle(ListeningTheme.secondary)
                        TextField(L10n.text("输入购入价格"), text: $amountText)
                            .keyboardType(.decimalPad)
                    }
                    if let referenceCNY {
                        Button {
                            currency = .cny
                            amountText = String(Int(referenceCNY))
                        } label: {
                            Label(L10n.format("填入参考售价 ¥%lld", Int64(referenceCNY)), systemImage: "tag")
                        }
                    }
                }
                if portfolio.price(for: device.id) != nil {
                    Section {
                        Button(L10n.text("清除该设备价格"), role: .destructive) {
                            portfolio.setPrice(nil, for: device.id)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(L10n.text("耳机价格"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("保存")) {
                        if let value = Double(amountText.trimmingCharacters(in: .whitespacesAndNewlines)), value > 0 {
                            portfolio.setPrice(DevicePriceEntry(amount: value, currency: currency), for: device.id)
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let existing = portfolio.price(for: device.id) {
                    currency = existing.currency
                    amountText = existing.amount.truncatingRemainder(dividingBy: 1) == 0
                        ? String(Int(existing.amount))
                        : String(format: "%.2f", existing.amount)
                }
            }
        }
    }
}
