import SwiftUI

#if !os(watchOS)
/// 1. 高频听力极限与听觉年龄测验（6 kHz – 20 kHz 自动爬升扫频 + 手动微调 + 听觉年龄参考）。
struct HearingLimitLabView: View {
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var audio = ListeningAudioLabEngine()
    @State private var confirmedVolume = false
    @State private var frequency: Double = 6000
    @State private var sweeping = false
    @State private var lockedResult: (freq: Int, tier: String)?
    @State private var sweepTask: Task<Void, Never>?

    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    var body: some View {
        List {
            Section {
                Text(localized("纯音频率覆盖 6 kHz 至 20 kHz，请在安静环境中佩戴耳机并将系统音量调至舒适低档。结果仅供日常参考，非医疗诊断。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Toggle(localized("我已佩戴耳机并将系统音量调至舒适低档"), isOn: $confirmedVolume)
                    .onChange(of: confirmedVolume) { ok in
                        if !ok { stopAll() }
                    }
            }

            Section(localized("当前纯音频率")) {
                HStack {
                    Text(localized("频率读数"))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(frequency.rounded()).formatted(.number.locale(locale))) Hz")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color.accentColor)
                }
                Slider(value: $frequency, in: 6000...20000, step: 50)
                    .onChange(of: frequency) { next in
                        guard confirmedVolume else { return }
                        if !sweeping {
                            audio.startTone(frequency: next)
                        }
                    }

                HStack(spacing: 10) {
                    Button {
                        startAutoSweep()
                    } label: {
                        Label(localized(sweeping ? "爬升扫频中…" : "开始自动扫频"), systemImage: "waveform.path.ecg")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!confirmedVolume || sweeping)

                    Button {
                        lockFrequency()
                    } label: {
                        Label(localized("我听不见了"), systemImage: "hand.raised")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(audio.mode != .hearingTone)
                }

                if audio.mode == .hearingTone {
                    Button(role: .destructive) {
                        stopAll()
                    } label: {
                        Label(localized("停止播放"), systemImage: "stop.circle")
                    }
                }
            }

            if let result = lockedResult {
                Section(localized("听觉年龄参考结果")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(result.freq.formatted(.number.locale(locale))) Hz")
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                        Text(localized(result.tier))
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                }
            }

            if let failure = audio.failure {
                Section {
                    Label(localized(failure), systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(localized("听力极限与听觉年龄"))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
        .onDisappear { stopAll() }
        .onChange(of: scenePhase) { phase in
            if phase != .active { stopAll() }
        }
        .onChange(of: audio.mode) { next in
            if next != .hearingTone && sweeping {
                sweepTask?.cancel()
                sweepTask = nil
                sweeping = false
            }
        }
    }

    private func startAutoSweep() {
        stopAll()
        lockedResult = nil
        frequency = 6000
        guard audio.startTone(frequency: 6000),
              audio.mode == .hearingTone,
              audio.isEngineRunning,
              audio.failure == nil else {
            sweeping = false
            return
        }
        sweeping = true
        sweepTask = Task {
            let start = Date()
            let duration = 18.0
            while !Task.isCancelled {
                guard audio.mode == .hearingTone, audio.isEngineRunning, audio.failure == nil else {
                    sweeping = false
                    sweepTask = nil
                    return
                }
                let progress = min(1.0, Date().timeIntervalSince(start) / duration)
                let current = 6000.0 * pow(20000.0 / 6000.0, progress)
                frequency = (current / 50.0).rounded() * 50.0
                audio.updateToneFrequency(current)
                if progress >= 1.0 {
                    guard audio.isEngineRunning, audio.failure == nil else {
                        stopAll()
                        return
                    }
                    stopAll()
                    evaluateAge(freq: 20000)
                    return
                }
                try? await Task.sleep(for: .milliseconds(45))
            }
        }
    }

    private func lockFrequency() {
        guard audio.mode == .hearingTone, audio.isEngineRunning, audio.failure == nil else {
            stopAll()
            return
        }
        let locked = Int(frequency.rounded())
        stopAll()
        evaluateAge(freq: locked)
    }

    private func evaluateAge(freq: Int) {
        let tier: String
        if freq >= 17500 {
            tier = "约 18–24 岁敏捷听觉（高频保留极佳）"
        } else if freq >= 15500 {
            tier = "约 25–34 岁均衡听觉（日常频段充沛）"
        } else if freq >= 13000 {
            tier = "约 35–49 岁沉稳听觉（高频温和衰减）"
        } else {
            tier = "约 50+ 岁或受耳机频响上限影响（可换用有线/高解析耳机复测）"
        }
        lockedResult = (freq, tier)
    }

    private func stopAll() {
        sweepTask?.cancel()
        sweepTask = nil
        sweeping = false
        audio.stop()
    }
}

/// 2. 360° 空间声场盲测雷达小游戏（8 方位圆盘 + 5 轮双耳空间定位计分）。
struct SpatialBlindTestView: View {
    private struct Direction: Identifiable, Equatable {
        let id: String
        let label: String
        let angle: Double
    }

    private let directions: [Direction] = [
        Direction(id: "n", label: "正前", angle: 0),
        Direction(id: "ne", label: "右前", angle: 45),
        Direction(id: "e", label: "正右", angle: 90),
        Direction(id: "se", label: "右后", angle: 135),
        Direction(id: "s", label: "正后", angle: 180),
        Direction(id: "sw", label: "左后", angle: 225),
        Direction(id: "w", label: "正左", angle: 270),
        Direction(id: "nw", label: "左前", angle: 315),
    ]

    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var audio = ListeningAudioLabEngine()
    @State private var round = 0
    @State private var hits = 0
    @State private var target: Direction?
    @State private var guessed: Direction?
    @State private var awaitingAnswer = false
    @State private var statusText = "戴好双耳耳机并关闭单声道音频，点击下方开始 5 轮盲测。"
    @State private var finalScore: String?
    @State private var nextRoundTask: Task<Void, Never>?
    @State private var gameSessionID = UUID()

    private let totalRounds = 5
    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text(localized(statusText))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                // 圆形 8 方位空间雷达按钮盘
                ZStack {
                    Circle()
                        .strokeBorder(Color.accentColor.opacity(0.24), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                        .frame(width: 220, height: 220)
                    Circle()
                        .strokeBorder(Color.accentColor.opacity(0.14), lineWidth: 1)
                        .frame(width: 130, height: 130)
                    VStack(spacing: 4) {
                        Image(systemName: "headphones")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                        if round > 0 && round <= totalRounds {
                            Text("\(round) / \(totalRounds)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    ForEach(directions) { dir in
                        let rad = (dir.angle - 90) * Double.pi / 180.0
                        let r: CGFloat = 112
                        Button {
                            submitGuess(dir)
                        } label: {
                            Text(localized(dir.label))
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(nodeColor(for: dir), in: Capsule())
                                .foregroundStyle(nodeForeground(for: dir))
                        }
                        .buttonStyle(.plain)
                        .disabled(!awaitingAnswer)
                        .offset(x: CGFloat(cos(rad)) * r, y: CGFloat(sin(rad)) * r)
                    }
                }
                .frame(width: 296, height: 296)
                .padding(.vertical, 6)

                HStack(spacing: 12) {
                    Button {
                        startGame()
                    } label: {
                        Label(localized(round == 0 ? "开始盲测" : "重新开始"), systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        if let target, awaitingAnswer, !audio.playSpatialCue(angleDegrees: target.angle) {
                            awaitingAnswer = false
                        }
                    } label: {
                        Label(localized("重听方位音"), systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!awaitingAnswer || target == nil)
                }

                if let finalScore {
                    VStack(spacing: 6) {
                        Text(finalScore)
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                        Text(localized(hits >= 4 ? "空间声场定位表现优异！" : "提示：若总是左右不分，请检查是否开启了单声道音频或戴反耳塞。"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                if let failure = audio.failure {
                    Label(localized(failure), systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(20)
        }
        .navigationTitle(localized("360° 空间声场盲测"))
        #if os(iOS)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
        .onDisappear { stopGame() }
        .onChange(of: scenePhase) { phase in
            if phase != .active { stopGame() }
        }
    }

    private func nodeColor(for dir: Direction) -> Color {
        if let guessed, let target {
            if dir == target { return Color.green.opacity(0.85) }
            if dir == guessed && guessed != target { return Color.red.opacity(0.82) }
        }
        return awaitingAnswer ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.14)
    }

    private func nodeForeground(for dir: Direction) -> Color {
        if let guessed, let target, (dir == target || dir == guessed) {
            return .white
        }
        return .primary
    }

    private func startGame() {
        nextRoundTask?.cancel()
        nextRoundTask = nil
        gameSessionID = UUID()
        round = 0
        hits = 0
        finalScore = nil
        nextRound()
    }

    private func stopGame() {
        nextRoundTask?.cancel()
        nextRoundTask = nil
        gameSessionID = UUID()
        awaitingAnswer = false
        audio.stop()
    }

    private func nextRound() {
        guessed = nil
        if round >= totalRounds {
            awaitingAnswer = false
            target = nil
            let pct = Int((Double(hits) / Double(totalRounds) * 100.0).rounded())
            finalScore = L10n.format("5 轮定位完成：命中 %lld/%lld（准确率 %lld%%）", Int64(hits), Int64(totalRounds), Int64(pct))
            statusText = "盲测完成，可点击重新开始再战一局。"
            return
        }
        let next = directions.randomElement() ?? directions[0]
        // 先确认空间方位音播放成功再开放答题计分，避免未戴耳机或音频失败时产生虚假成绩。
        guard audio.playSpatialCue(angleDegrees: next.angle), audio.mode == .spatialCue, audio.isEngineRunning, audio.failure == nil else {
            awaitingAnswer = false
            target = nil
            return
        }
        round += 1
        target = next
        awaitingAnswer = true
        statusText = L10n.format("第 %lld/%lld 轮：请聆听提示音并点击对应方位", Int64(round), Int64(totalRounds))
    }

    private func submitGuess(_ dir: Direction) {
        guard awaitingAnswer, audio.failure == nil, let target else { return }
        awaitingAnswer = false
        guessed = dir
        if dir == target {
            hits += 1
            statusText = L10n.format("精准命中：%@！", localized(target.label))
        } else {
            statusText = L10n.format("实际方向是：%@", localized(target.label))
        }
        nextRoundTask?.cancel()
        let session = gameSessionID
        nextRoundTask = Task {
            try? await Task.sleep(for: .milliseconds(950))
            guard !Task.isCancelled, session == gameSessionID else { return }
            nextRound()
        }
    }
}

/// 3. 冬日音景 5 轨混音器（雪夜风 / 窗外雨 / 壁炉 / 深夜列车 / 粉噪 + 3 预设 + 专注渐弱定时）。
struct WinterSoundscapeView: View {
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var audio = ListeningAudioLabEngine()
    @State private var timerMinutes = 0
    @State private var remainSeconds = 0
    @State private var countdownTask: Task<Void, Never>?

    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    var body: some View {
        List {
            Section(localized("快速场景预设")) {
                HStack(spacing: 8) {
                    ForEach(ListeningAudioLabEngine.SoundPreset.allCases) { preset in
                        Button(localized(preset.title)) {
                            if audio.applyPreset(preset), audio.mode == .soundscape, audio.isEngineRunning {
                                startTimerIfNeeded()
                            } else {
                                clearCountdown()
                            }
                        }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 2)
            }

            Section(localized("5 轨环境声混音")) {
                ForEach(ListeningAudioLabEngine.SoundTrack.allCases) { track in
                    let val = audio.trackLevels[track, default: 0]
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Label(localized(track.title), systemImage: track.symbol)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(Int((val * 100).rounded()))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { audio.trackLevels[track, default: 0] },
                                set: { audio.setTrackLevel(track, value: $0) }
                            ),
                            in: 0...1
                        )
                    }
                    .padding(.vertical, 2)
                }
            }

            Section(localized("专注定时关闭")) {
                Picker(localized("定时关闭"), selection: $timerMinutes) {
                    Text(localized("不限时长")).tag(0)
                    Text(localized("15 分钟")).tag(15)
                    Text(localized("30 分钟")).tag(30)
                    Text(localized("60 分钟")).tag(60)
                }
                .onChange(of: timerMinutes) { _ in
                    if audio.mode == .soundscape { startTimerIfNeeded() }
                }

                if remainSeconds > 0 {
                    HStack {
                        Text(localized("剩余专注时间"))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%02d:%02d", remainSeconds / 60, remainSeconds % 60))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                    }
                }

                Button {
                    if audio.mode == .soundscape {
                        stopMixer()
                    } else if audio.startSoundscape(), audio.mode == .soundscape, audio.isEngineRunning {
                        startTimerIfNeeded()
                    } else {
                        clearCountdown()
                    }
                } label: {
                    Label(localized(audio.mode == .soundscape ? "停止音景播放" : "播放冬日音景"),
                          systemImage: audio.mode == .soundscape ? "stop.fill" : "play.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            if let failure = audio.failure {
                Section {
                    Label(localized(failure), systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(localized("冬日音景混音器"))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
        .onDisappear { stopMixer() }
        .onChange(of: scenePhase) { if $0 == .background { stopMixer() } }
        .onChange(of: audio.mode) { if $0 != .soundscape && remainSeconds > 0 { clearCountdown() } }
    }

    private func clearCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        remainSeconds = 0
    }

    private func startTimerIfNeeded() {
        clearCountdown()
        guard audio.mode == .soundscape, audio.isEngineRunning else { return }
        audio.setMasterFade(1.0)
        guard timerMinutes > 0 else { return }
        remainSeconds = timerMinutes * 60
        countdownTask = Task {
            while !Task.isCancelled && remainSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                remainSeconds -= 1
                if remainSeconds <= 6 && remainSeconds > 0 { audio.setMasterFade(Double(remainSeconds) / 6.0) }
                if remainSeconds <= 0 { stopMixer(); return }
            }
        }
    }

    private func stopMixer() {
        clearCountdown()
        audio.stop()
    }
}

/// 4. WHO 安全聆听预算交互计算器（55–105 dB 实时换算每日/每周推荐上限）。
struct WHOBudgetCalculatorView: View {
    @Environment(\.locale) private var locale
    @State private var db: Double = 75

    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }

    var body: some View {
        let weeklyHours = 40.0 * pow(2.0, (80.0 - db) / 3.0)
        let dailyHours = min(24.0, weeklyHours / 7.0)
        let riskColor: Color = db >= 90 ? .red : (db >= 80 ? .orange : .green)
        let riskRatio: Double = db >= 90 ? 0.95 : (db >= 80 ? min(0.86, 0.54 + (db - 80) * 0.035) : (db >= 74 ? 0.40 : 0.22))

        List {
            Section(localized("模拟当前佩戴音量")) {
                HStack {
                    Text(localized("估算声压级"))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(db)) dB")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(riskColor)
                }
                Slider(value: $db, in: 55...105, step: 1)
                ProgressView(value: riskRatio)
                    .tint(riskColor)
            }

            Section(localized("WHO 安全预算参考")) {
                LabeledContent(localized("每日推荐上限"), value: formatAllowance(dailyHours))
                LabeledContent(
                    localized("每周推荐上限"),
                    value: weeklyHours >= 168 ? localized("基本无上限") : String(format: "%.1f h", weeklyHours)
                )
                Text(localized(tipMessage))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(localized("WHO 安全聆听预算"))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
    }

    private var tipMessage: String {
        if db >= 90 { return "高强度声压预警！建议立即调小音量并缩短佩戴时长。" }
        if db >= 80 { return "接近或达到 WHO 警戒线（类似喧闹地铁），记得控制累计时长。" }
        if db >= 74 { return "日常适中音量，配合降噪耳机可在嘈杂环境把音量进一步降回 70 dB 以下。" }
        return "温柔舒缓的护耳响度，长期听也很轻松。"
    }

    private func formatAllowance(_ hours: Double) -> String {
        if hours >= 24 { return localized("全天（24 小时内无风险）") }
        if hours >= 1 { return String(format: "%.1f h", hours) }
        return "\(max(1, Int((hours * 60).rounded()))) min"
    }
}
#endif
