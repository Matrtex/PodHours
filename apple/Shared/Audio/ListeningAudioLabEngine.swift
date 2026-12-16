// 原生音频合成引擎：高频听力扫频、空间声场方位音与白噪音混音。

import AVFAudio
import Combine
import Foundation
import os

/// 跨平台实时听音实验室音频引擎（支持 iOS / macOS / visionOS）：
/// 纯数学合成高频纯音/自动扫频、360° 空间声场双耳方位铃音与 5 轨冬日音景混音，零音频体积占用。
@MainActor
final class ListeningAudioLabEngine: ObservableObject {
    enum Mode: Equatable {
        case idle
        case hearingTone
        case spatialCue
        case soundscape
    }

    enum SoundTrack: String, CaseIterable, Identifiable {
        case wind, rain, fire, train, pink
        var id: String { rawValue }

        var title: String {
            switch self {
            case .wind: return "雪夜寒风"
            case .rain: return "窗外细雨"
            case .fire: return "温暖壁炉"
            case .train: return "深夜列车"
            case .pink: return "护耳粉噪"
            }
        }

        var symbol: String {
            switch self {
            case .wind: return "wind"
            case .rain: return "cloud.rain"
            case .fire: return "flame"
            case .train: return "tram"
            case .pink: return "waveform.path"
            }
        }
    }

    enum SoundPreset: String, CaseIterable, Identifiable {
        case winter, rainy, train
        var id: String { rawValue }

        var title: String {
            switch self {
            case .winter: return "炉火雪夜"
            case .rainy: return "窗外细雨"
            case .train: return "深夜列车"
            }
        }

        var levels: [SoundTrack: Double] {
            switch self {
            case .winter: return [.wind: 0.40, .rain: 0.10, .fire: 0.55, .train: 0.00, .pink: 0.12]
            case .rainy: return [.wind: 0.18, .rain: 0.68, .fire: 0.00, .train: 0.00, .pink: 0.20]
            case .train: return [.wind: 0.10, .rain: 0.15, .fire: 0.00, .train: 0.65, .pink: 0.18]
            }
        }
    }

    private struct RenderState {
        var mode: Mode = .idle
        var toneFreq: Double = 6000
        var tonePhase: Double = 0
        var toneGain: Double = 0.03

        // 空间声场双耳参数（ILD 左右增益 + ITD 延迟样本 + 后方柔暗低通）
        var cueSampleIndex: Int = 0
        var cueTotalSamples: Int = 0
        var cueLeftGain: Double = 0.5
        var cueRightGain: Double = 0.5
        var cueLeftDelay: Int = 0
        var cueRightDelay: Int = 0
        var cueBackDarken: Double = 0.0
        var cueLpStateL: Double = 0.0
        var cueLpStateR: Double = 0.0

        // 5 轨冬日音景混音参数与低开销滤波状态
        var windLevel: Double = 0.35
        var rainLevel: Double = 0.45
        var fireLevel: Double = 0.25
        var trainLevel: Double = 0.0
        var pinkLevel: Double = 0.15
        var masterFade: Double = 1.0
        var rng: UInt64 = 0x5EED_CAFE_1234_5678
        var b0: Double = 0
        var b1: Double = 0
        var b2: Double = 0
        var lpWind: Double = 0
        var lpFire: Double = 0
        var lpTrain: Double = 0
        var lfoPhase: Double = 0
        var lastWhite: Double = 0
    }

    @Published private(set) var mode: Mode = .idle
    @Published private(set) var failure: String?
    @Published var trackLevels: [SoundTrack: Double] = [
        .wind: 0.35, .rain: 0.45, .fire: 0.25, .train: 0.0, .pink: 0.15
    ]

    private let stateLock = OSAllocatedUnfairLock(initialState: RenderState())
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var cueStopTask: Task<Void, Never>?
    private var configObserver: NSObjectProtocol?
    private var routeObserver: NSObjectProtocol?
    private var engineSessionToken = UUID()
    #if !os(macOS)
    private var previousSession: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?
    private var sessionActive = false
    #endif

    var isEngineRunning: Bool { engine?.isRunning == true }

    nonisolated static let labUsedKey = "headphoneTools.labUsed"

    deinit {
        if let observer = configObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let observer = routeObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        engine?.stop()
    }

    func markLabUsed() {
        UserDefaults.standard.set(true, forKey: Self.labUsedKey)
    }

    @discardableResult
    func startTone(frequency: Double) -> Bool {
        let clamped = max(2000, min(20000, frequency))
        markLabUsed()
        if mode == .hearingTone, engine?.isRunning == true, failure == nil {
            stateLock.withLock { st in
                st.mode = .hearingTone
                st.toneFreq = clamped
                st.toneGain = 0.028
            }
            return true
        }
        if mode != .idle {
            stop()
        }
        stateLock.withLock { st in
            st.mode = .hearingTone
            st.toneFreq = clamped
            st.toneGain = 0.028
        }
        guard startAudioGraph(targetMode: .hearingTone, requireExternalHeadphones: true) else { return false }
        mode = .hearingTone
        return true
    }

    func updateToneFrequency(_ frequency: Double) {
        let clamped = max(2000, min(20000, frequency))
        stateLock.withLock { st in
            st.toneFreq = clamped
        }
    }

    /// 播放 360° 空间声场 8 方位提示双铃音（angleDeg: 0=正前, 90=正右, 180=正后, 270=正左）。
    @discardableResult
    func playSpatialCue(angleDegrees: Double) -> Bool {
        stop()
        markLabUsed()
        let rad = angleDegrees * Double.pi / 180.0
        let pan = sin(rad) // -1 正左 ~ +1 正右
        let front = cos(rad) // +1 正前 ~ -1 正后
        // 结合恒定功率 ILD（左右响度差）与约 0.65ms ITD（双耳时间差）
        let leftGain = sqrt(max(0.06, (1.0 - pan) * 0.5)) * (front < -0.2 ? 0.84 : 1.0)
        let rightGain = sqrt(max(0.06, (1.0 + pan) * 0.5)) * (front < -0.2 ? 0.84 : 1.0)
        let maxDelaySamples = 28 // ~0.63ms @ 44.1kHz
        let delay = Int((abs(pan) * Double(maxDelaySamples)).rounded())
        let backDarken = front < -0.2 ? 0.68 : 0.12

        stateLock.withLock { st in
            st.mode = .spatialCue
            st.cueSampleIndex = 0
            st.cueTotalSamples = Int(44100.0 * 0.65)
            st.cueLeftGain = leftGain
            st.cueRightGain = rightGain
            st.cueLeftDelay = pan > 0 ? delay : 0
            st.cueRightDelay = pan < 0 ? delay : 0
            st.cueBackDarken = backDarken
            st.cueLpStateL = 0
            st.cueLpStateR = 0
        }
        guard startAudioGraph(targetMode: .spatialCue, requireExternalHeadphones: true) else { return false }
        mode = .spatialCue
        cueStopTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(720))
            guard !Task.isCancelled, let self, self.mode == .spatialCue else { return }
            self.stop()
        }
        return true
    }

    @discardableResult
    func startSoundscape() -> Bool {
        stop()
        markLabUsed()
        syncTrackLevelsToAudio(fade: 1.0)
        stateLock.withLock { st in
            st.mode = .soundscape
            st.masterFade = 1.0
        }
        guard startAudioGraph(targetMode: .soundscape, requireExternalHeadphones: false) else { return false }
        mode = .soundscape
        return true
    }

    func setTrackLevel(_ track: SoundTrack, value: Double) {
        let clamped = max(0.0, min(1.0, value))
        trackLevels[track] = clamped
        syncTrackLevelsToAudio()
    }

    @discardableResult
    func applyPreset(_ preset: SoundPreset) -> Bool {
        for (track, val) in preset.levels {
            trackLevels[track] = val
        }
        syncTrackLevelsToAudio()
        if mode != .soundscape {
            return startSoundscape()
        }
        return isEngineRunning && failure == nil
    }

    func setMasterFade(_ factor: Double) {
        let clamped = max(0.0, min(1.0, factor))
        stateLock.withLock { st in
            st.masterFade = clamped
        }
    }

    func stop() {
        cueStopTask?.cancel()
        cueStopTask = nil
        engineSessionToken = UUID()
        if let observer = configObserver {
            NotificationCenter.default.removeObserver(observer)
            configObserver = nil
        }
        if let observer = routeObserver {
            NotificationCenter.default.removeObserver(observer)
            routeObserver = nil
        }
        stateLock.withLock { st in
            st.mode = .idle
        }
        engine?.stop()
        if let node = sourceNode {
            engine?.detach(node)
        }
        sourceNode = nil
        engine = nil
        mode = .idle
        #if !os(macOS)
        restoreAudioSession()
        #endif
    }

    #if !os(macOS)
    private func restoreAudioSession() {
        let session = AVAudioSession.sharedInstance()
        if sessionActive {
            try? session.setActive(false, options: [.notifyOthersOnDeactivation])
            sessionActive = false
        }
        if let previousSession {
            try? session.setCategory(previousSession.0, mode: previousSession.1, options: previousSession.2)
            self.previousSession = nil
        }
    }
    #endif

    private static func externalHeadphoneRouteID() -> [String]? {
        #if os(macOS)
        guard case .outputs(let outputs) = AudioOutputReader.read(), !outputs.isEmpty,
              outputs.allSatisfy({ [.headphones, .bluetooth, .usb].contains($0.connection) }) else { return nil }
        return outputs.map(\.id)
        #else
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let external: [AVAudioSession.Port] = [.headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio]
        guard !outputs.isEmpty, outputs.allSatisfy({ external.contains($0.portType) }) else { return nil }
        return outputs.map(\.uid)
        #endif
    }

    private func syncTrackLevelsToAudio(fade: Double? = nil) {
        let levels = trackLevels
        stateLock.withLock { st in
            st.windLevel = levels[.wind, default: 0]
            st.rainLevel = levels[.rain, default: 0]
            st.fireLevel = levels[.fire, default: 0]
            st.trainLevel = levels[.train, default: 0]
            st.pinkLevel = levels[.pink, default: 0]
            if let fade { st.masterFade = fade }
        }
    }

    private func startAudioGraph(targetMode: Mode, requireExternalHeadphones: Bool) -> Bool {
        failure = nil
        do {
            #if !os(macOS)
            let session = AVAudioSession.sharedInstance()
            let previous = (session.category, session.mode, session.categoryOptions)
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            previousSession = previous
            try session.setActive(true)
            sessionActive = true
            #endif

            if requireExternalHeadphones, Self.externalHeadphoneRouteID() == nil {
                stop()
                failure = "请将耳机设为当前音频输出后再进行实验。"
                return false
            }

            let audioEngine = AVAudioEngine()
            let sampleRate = 44100.0
            guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
                stop()
                failure = "无法初始化音频输出格式。"
                return false
            }

            let lock = stateLock
            let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
                let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
                guard abl.count >= 2,
                      let leftPtr = abl[0].mData?.assumingMemoryBound(to: Float.self),
                      let rightPtr = abl[1].mData?.assumingMemoryBound(to: Float.self) else {
                    return noErr
                }

                let frames = Int(frameCount)
                lock.withLock { st in
                    Self.render(frames: frames, sampleRate: sampleRate, left: leftPtr, right: rightPtr, state: &st)
                }
                return noErr
            }

            audioEngine.attach(node)
            audioEngine.connect(node, to: audioEngine.mainMixerNode, format: format)
            audioEngine.prepare()
            try audioEngine.start()
            let sessionToken = UUID()
            self.engineSessionToken = sessionToken
            self.engine = audioEngine
            self.sourceNode = node
            // 监听输出设备切换/采样率变化，使用可并发传输的会话令牌比对避免捕获非 Sendable 引擎实例。
            configObserver = NotificationCenter.default.addObserver(
                forName: .AVAudioEngineConfigurationChange,
                object: audioEngine,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.engineSessionToken == sessionToken else { return }
                    self.stop()
                    self.failure = "音频输出设备或采样率已变更，播放已自动暂停，请重新开始。"
                }
            }
            #if !os(macOS)
            if requireExternalHeadphones {
                routeObserver = NotificationCenter.default.addObserver(
                    forName: AVAudioSession.routeChangeNotification,
                    object: AVAudioSession.sharedInstance(),
                    queue: .main
                ) { [weak self] _ in
                    Task { @MainActor [weak self] in
                        guard let self, self.engineSessionToken == sessionToken else { return }
                        if Self.externalHeadphoneRouteID() == nil {
                            self.stop()
                            self.failure = "请将耳机设为当前音频输出后再进行实验。"
                        }
                    }
                }
            }
            #endif
            return true
        } catch {
            stop()
            failure = "无法播放音频，请确认耳机连接和系统音频权限。"
            return false
        }
    }

    private nonisolated static func nextRandom(_ state: inout UInt64) -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let bits = (state >> 11) & 0x1F_FFFF_FFFF_FFFF
        return Double(bits) / Double(1 << 53) * 2.0 - 1.0
    }

    private nonisolated static func bellWave(at t: Double) -> Double {
        var sum = 0.0
        let notes: [(start: Double, freq: Double)] = [(0.02, 587.33), (0.23, 880.0)]
        for note in notes {
            let dt = t - note.start
            if dt >= 0 && dt <= 0.36 {
                let attack = min(1.0, dt / 0.015)
                let decay = exp(-dt * 9.5)
                let phase = 2.0 * Double.pi * note.freq * dt
                // 柔和三角波叠加泛音，听感温润且空间指向清晰
                let tri = (2.0 / Double.pi) * asin(sin(phase))
                sum += 0.24 * attack * decay * (0.75 * tri + 0.25 * sin(phase * 2.0))
            }
        }
        return sum
    }

    private nonisolated static func render(
        frames: Int,
        sampleRate: Double,
        left: UnsafeMutablePointer<Float>,
        right: UnsafeMutablePointer<Float>,
        state st: inout RenderState
    ) {
        switch st.mode {
        case .idle:
            for i in 0..<frames { left[i] = 0; right[i] = 0 }

        case .hearingTone:
            let step = 2.0 * Double.pi * st.toneFreq / sampleRate
            for i in 0..<frames {
                let sample = Float(sin(st.tonePhase) * st.toneGain)
                st.tonePhase += step
                if st.tonePhase > 2.0 * Double.pi { st.tonePhase -= 2.0 * Double.pi }
                left[i] = sample
                right[i] = sample
            }

        case .spatialCue:
            let alpha = 1.0 - st.cueBackDarken
            for i in 0..<frames {
                let idx = st.cueSampleIndex
                st.cueSampleIndex += 1
                if idx >= st.cueTotalSamples {
                    left[i] = 0
                    right[i] = 0
                    continue
                }
                let tL = Double(max(0, idx - st.cueLeftDelay)) / sampleRate
                let tR = Double(max(0, idx - st.cueRightDelay)) / sampleRate
                let rawL = bellWave(at: tL) * st.cueLeftGain
                let rawR = bellWave(at: tR) * st.cueRightGain
                st.cueLpStateL += alpha * (rawL - st.cueLpStateL)
                st.cueLpStateR += alpha * (rawR - st.cueLpStateR)
                left[i] = Float(max(-0.9, min(0.9, st.cueLpStateL)))
                right[i] = Float(max(-0.9, min(0.9, st.cueLpStateR)))
            }

        case .soundscape:
            let lfoStep = 2.0 * Double.pi * 0.16 / sampleRate
            for i in 0..<frames {
                let white = nextRandom(&st.rng)
                // 三阶粉噪滤波
                st.b0 = 0.997 * st.b0 + white * 0.029
                st.b1 = 0.985 * st.b1 + white * 0.032
                st.b2 = 0.950 * st.b2 + white * 0.048
                let pink = (st.b0 + st.b1 + st.b2) * 0.18

                // 雪夜寒风：慢速 LFO 调制柔风低通
                st.lfoPhase += lfoStep
                if st.lfoPhase > 2.0 * Double.pi { st.lfoPhase -= 2.0 * Double.pi }
                let windCut = 0.03 + 0.025 * (0.5 + 0.5 * sin(st.lfoPhase))
                st.lpWind += windCut * (pink - st.lpWind)
                let wind = st.lpWind * 1.45

                // 窗外细雨：高频细碎雨丝（一阶差分高通）
                let rain = (white - st.lastWhite) * 0.075
                st.lastWhite = white

                // 温暖壁炉：低频火光底噪 + 稀疏微裂噼啪
                st.lpFire += 0.055 * (pink - st.lpFire)
                let crackle = (abs(white) > 0.9975 ? white * 0.24 : 0.0)
                let fire = st.lpFire * 1.3 + crackle

                // 深夜列车：低沉轨道节律嗡鸣
                st.lpTrain += 0.018 * (pink - st.lpTrain)
                let cadence = 0.72 + 0.28 * sin(st.lfoPhase * 9.0)
                let train = st.lpTrain * 1.85 * cadence

                let mix = (wind * st.windLevel * 0.22
                           + rain * st.rainLevel * 0.18
                           + fire * st.fireLevel * 0.20
                           + train * st.trainLevel * 0.24
                           + pink * st.pinkLevel * 0.18) * st.masterFade
                let clamped = Float(max(-0.85, min(0.85, mix)))
                left[i] = clamped
                right[i] = clamped
            }
        }
    }
}
