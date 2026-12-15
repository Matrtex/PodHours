// 概览页实时佩戴计时卡片、独立今日时长圆环卡片与手动补记佩戴表单。

import SwiftUI

/// 概览页「正在佩戴」实时卡片：监测当前音频路由耳机并实时计时，支持未佩戴时自动隐藏。
struct LiveWearingCard: View {
    let onOpenManual: () -> Void
    @ObservedObject private var monitor = AudioRouteBatteryMonitor.shared
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @Environment(\.allowsManualSession) private var allowsManualSession

    var body: some View {
        let wearing = monitor.activeDeviceName != nil
        let isRegular = horizontalSize == .regular
        let badgeSize: CGFloat = isRegular ? 40 : 34
        if wearing || !preferences.autoHideLiveWearing {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: isRegular ? 12 : 10) {
                    Image(systemName: wearing ? "beats.headphones" : "headphones")
                        .font(.system(size: isRegular ? 18 : 15, weight: .semibold))
                        .foregroundStyle(wearing ? ListeningTheme.mint : ListeningTheme.secondary)
                        .frame(width: badgeSize, height: badgeSize)
                        .background((wearing ? ListeningTheme.mint : ListeningTheme.secondary).opacity(0.14),
                                    in: RoundedRectangle(cornerRadius: isRegular ? 12 : 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(L10n.text("正在佩戴"))
                                .font(.subheadline.weight(.semibold))
                            if wearing {
                                Circle()
                                    .fill(ListeningTheme.mint)
                                    .frame(width: 7, height: 7)
                            }
                        }
                        Text(wearing
                             ? (monitor.activeDeviceName ?? L10n.text("外接耳机"))
                             : L10n.text("当前未检测到耳机连接"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    if allowsManualSession {
                        Button(action: onOpenManual) {
                            Label(L10n.text("补记"), systemImage: "plus.circle")
                                .font(.caption.weight(.semibold))
                        }
                        .listeningActionStyle()
                        .buttonBorderShape(.capsule)
                    }
                }

                if wearing {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        WearingElapsedText(startedAt: monitor.activeSessionStartedAt)
                        Text(monitor.activePortSummary)
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                        Spacer()
                        if let battery = monitor.standardBatteryPercent {
                            Label("\(battery)%", systemImage: "battery.100")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(battery <= 20 ? ListeningTheme.rose : ListeningTheme.mint)
                        }
                    }
                } else {
                    Toggle(L10n.text("未佩戴时自动隐藏此卡片"), isOn: $preferences.autoHideLiveWearing)
                        .font(.caption)
                        .tint(ListeningTheme.accent)
                }
            }
            .listeningPanel()
            .onAppear { monitor.refreshRoute() }
        }
    }

    fileprivate static func formatElapsed(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}

/// 仅将实时计时数字本身纳入 1 秒局部刷新，避免整张磨砂玻璃卡片每秒重绘。
private struct WearingElapsedText: View {
    let startedAt: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = startedAt.map { max(0, context.date.timeIntervalSince($0)) } ?? 0
            Text(LiveWearingCard.formatElapsed(elapsed))
                .font(.system(.title2, design: .rounded, weight: .bold).monospacedDigit())
                .foregroundStyle(ListeningTheme.mint)
        }
    }
}

/// 独立「今日时长圆环」卡片：与 24 小时时间线分离，可在「整理概览」中单独排序或隐藏。
struct TodayRingCard: View {
    let seconds: Double
    let goalMinutes: Int
    let isToday: Bool
    let accent: Color
    let highlight: Color

    var body: some View {
        let target = Double(goalMinutes > 0 ? goalMinutes : 120) * 60
        let ratio = min(1.0, seconds / max(60, target))
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(accent.opacity(0.14), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: CGFloat(ratio))
                    .stroke(
                        AngularGradient(colors: [accent, highlight, accent], center: .center),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text(ratio, format: .percent.precision(.fractionLength(0)))
                        .font(.system(.headline, design: .rounded, weight: .bold).monospacedDigit())
                    Text(goalMinutes > 0 ? L10n.text("目标进度") : L10n.text("日参考"))
                        .font(.caption2)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 6) {
                Label(L10n.text(isToday ? "今日时长圆环" : "当日时长圆环"), systemImage: "circle.dashed.inset.filled")
                    .listeningSectionHeading()
                    .foregroundStyle(accent)
                Text(Fmt.hm(seconds))
                    .font(.system(.title2, design: .rounded, weight: .bold).monospacedDigit())
                Text(goalMinutes > 0
                     ? L10n.format("每日目标 %@", Fmt.hm(target))
                     : L10n.text("可在「个人 → 每日时长目标」自定义圆环上限"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .listeningPanel()
    }
}

/// 手动补记佩戴时长表单弹窗：新增、编辑或删除本地补记记录（不写入 HealthKit）。
struct ManualSessionSheet: View {
    let devices: [DeviceStats]
    var defaultDevice: DeviceStats? = nil
    var defaultDate: Date = Date()
    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var store = ManualSessionStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var editingID: String?
    @State private var startDate: Date = Date().addingTimeInterval(-1800)
    @State private var durationMinutes: Int = 30
    @State private var selectedDeviceID: String = ""
    @State private var customDeviceName: String = ""
    @State private var estimatedDb: Double = 65
    @State private var note: String = ""
    @State private var saveError = false

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.text(editingID == nil ? "新增补记记录" : "编辑补记记录")) {
                    DatePicker(L10n.text("开始时间"), selection: $startDate, in: ...Date())
                    Stepper(L10n.format("佩戴时长 %lld 分钟", Int64(durationMinutes)),
                            value: $durationMinutes, in: 5...720, step: 5)
                    if endsInFuture {
                        Label(L10n.text("结束时间不能晚于当前时间，请调早开始时间或缩短佩戴时长。"),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if !devices.isEmpty {
                        Picker(L10n.text("选择耳机"), selection: $selectedDeviceID) {
                            Text(L10n.text("手动输入耳机名称")).tag("")
                            ForEach(devices) { device in
                                Text(preferences.name(for: device)).tag(device.id)
                            }
                        }
                    }
                    if selectedDeviceID.isEmpty {
                        TextField(L10n.text("耳机名称（如 AirPods Pro 2）"), text: $customDeviceName)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(L10n.text("估算平均音量"))
                            Spacer()
                            Text("\(Int(estimatedDb.rounded())) dB")
                                .monospacedDigit()
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        Slider(value: $estimatedDb, in: 45...95, step: 1)
                    }
                    TextField(L10n.text("备注（可选，如通勤 / 播客）"), text: $note)
                    Button {
                        saveCurrent()
                    } label: {
                        Label(L10n.text(editingID == nil ? "保存补记记录" : "更新补记记录"), systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSave)
                }

                Section {
                    Label(L10n.text("手动补记仅保存在本机并合并入应用内统计，绝不会修改或写入 Apple 健康原始记录。"),
                          systemImage: "lock.shield")
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }

                if !store.sessions.isEmpty {
                    Section(L10n.text("已补记记录")) {
                        ForEach(store.sessions) { item in
                            Button {
                                loadForEdit(item)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.deviceName)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(ListeningTheme.text)
                                        Text("\(Fmt.date(item.start)) \(Fmt.time(item.start)) · \(Int(item.avgDb)) dB")
                                            .font(.caption)
                                            .foregroundStyle(ListeningTheme.secondary)
                                        if !item.note.isEmpty {
                                            Text(item.note)
                                                .font(.caption2)
                                                .foregroundStyle(ListeningTheme.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text(Fmt.hm(item.durationSeconds))
                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                        .foregroundStyle(ListeningTheme.accent)
                                }
                            }
                        }
                        .onDelete { offsets in
                            for idx in offsets {
                                store.remove(id: store.sessions[idx].id)
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.text("手动补记佩戴"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("关闭"))
                }
            }
            .onAppear {
                if let defaultDevice {
                    selectedDeviceID = defaultDevice.id
                }
                let cal = Calendar.current
                let now = Date()
                if !cal.isDateInToday(defaultDate) {
                    let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: defaultDate) ?? defaultDate
                    startDate = min(noon, now.addingTimeInterval(-Double(durationMinutes * 60)))
                }
            }
            .alert(L10n.text("保存失败，原有记录已保留。"), isPresented: $saveError) {
                Button(L10n.text("好"), role: .cancel) {}
            }
        }
    }

    private var endsInFuture: Bool {
        startDate.addingTimeInterval(Double(durationMinutes * 60)) > Date()
    }

    private var canSave: Bool {
        guard !endsInFuture, startDate < Date() else { return false }
        if !selectedDeviceID.isEmpty { return true }
        return !customDeviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func loadForEdit(_ item: ManualListeningSession) {
        editingID = item.id
        startDate = item.start
        durationMinutes = max(5, Int((item.durationSeconds / 60).rounded()))
        if devices.contains(where: { $0.id == item.deviceID }) {
            selectedDeviceID = item.deviceID
            customDeviceName = ""
        } else {
            selectedDeviceID = ""
            customDeviceName = item.deviceName
        }
        estimatedDb = item.avgDb
        note = item.note
    }

    private func saveCurrent() {
        let now = Date()
        let durationSeconds = Double(durationMinutes * 60)
        // 严格禁止提前统计尚未发生的未来佩戴时长。
        guard startDate < now, startDate.addingTimeInterval(durationSeconds) <= now else { return }
        let matched = devices.first { $0.id == selectedDeviceID }
        let name = matched.map { preferences.name(for: $0) }
            ?? customDeviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let entry = ManualListeningSession(
            id: editingID ?? UUID().uuidString,
            start: startDate,
            durationSeconds: durationSeconds,
            deviceID: matched?.id ?? "",
            deviceName: String(name.prefix(48)),
            model: matched.flatMap { preferences.model(for: $0) ?? $0.model } ?? "",
            avgDb: estimatedDb,
            note: String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        )
        if store.upsert(entry) {
            editingID = nil
            note = ""
            dismiss()
        } else {
            saveError = true
        }
    }
}
