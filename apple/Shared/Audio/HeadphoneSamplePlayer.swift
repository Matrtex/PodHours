// 低频贴合测试音与清洁扫频信号合成播放器。

import AVFAudio
import Combine
import Foundation

@MainActor
final class HeadphoneSamplePlayer: ObservableObject {
    enum Channel: Equatable {
        case left, right, sweep
    }

    @Published private(set) var channel: Channel?
    @Published private(set) var failure: String?
    private var player: AVAudioPlayer?
    private var finishTask: Task<Void, Never>?

    func play(_ target: Channel) {
        stop()
        failure = nil
        do {
            #if !os(macOS)
            let session = AVAudioSession.sharedInstance()
            let previous = (session.category, session.mode, session.categoryOptions)
            do {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                self.previousSession = previous
                try session.setActive(true)
                sessionActive = true
            } catch {
                stop()
                throw error
            }
            #endif
            guard let routeID = Self.externalRouteID() else {
                stop()
                failure = "请将耳机设为当前音频输出后再试听。"
                return
            }
            let player = try AVAudioPlayer(data: Self.sample(target))
            guard player.play() else {
                stop()
                failure = "无法播放试听，请检查系统音频输出后重试。"
                return
            }
            self.player = player
            channel = target
            finishTask = Task { [weak self] in
                for _ in 0..<13 {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled, let self else { return }
                    if Self.externalRouteID() != routeID {
                        self.stop()
                        return
                    }
                }
                self?.stop()
            }
        } catch {
            stop()
            failure = "无法播放试听，请检查系统音频输出后重试。"
        }
    }

    func stop() {
        finishTask?.cancel()
        finishTask = nil
        player?.stop()
        player = nil
        channel = nil
        #if !os(macOS)
        restoreSession()
        #endif
    }

    #if !os(macOS)
    private var previousSession: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?
    private var sessionActive = false

    private func restoreSession() {
        let session = AVAudioSession.sharedInstance()
        if sessionActive {
            try? session.setActive(false)
            sessionActive = false
        }
        if let previousSession {
            try? session.setCategory(previousSession.0, mode: previousSession.1, options: previousSession.2)
            self.previousSession = nil
        }
    }
    #endif

    private static func externalRouteID() -> [String]? {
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

    // 固定生成 1.2 秒低振幅信号，左右检查只输出一侧，扫频使用更低振幅。
    private static func sample(_ side: Channel) -> Data {
        let rate: UInt32 = 24_000
        let frames = Int(rate) * 6 / 5
        let fadeFrames = Int(rate) / 8
        let pcmBytes = UInt32(frames * 4)
        var data = Data()
        data.reserveCapacity(Int(pcmBytes) + 44)

        func append<T: FixedWidthInteger>(_ value: T) {
            var littleEndian = value.littleEndian
            withUnsafeBytes(of: &littleEndian) { data.append(contentsOf: $0) }
        }

        data.append(contentsOf: "RIFF".utf8)
        append(pcmBytes + 36)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(2))
        append(rate)
        append(rate * 4)
        append(UInt16(4))
        append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(pcmBytes)

        for frame in 0..<frames {
            let time = Double(frame) / Double(rate)
            let gain = Double(min(frame, frames - 1 - frame, fadeFrames)) / Double(fadeFrames)
            let wave: Double
            if side == .sweep {
                wave = 0.025 * sin(2 * .pi * (160 * time + 225 * time * time))
            } else {
                wave = 0.035 * (0.75 * sin(2 * .pi * 220 * time) + 0.25 * sin(2 * .pi * 440 * time))
            }
            let sample = Int16(Double(Int16.max) * gain * wave)
            append(side == .right ? Int16(0) : sample)
            append(side == .left ? Int16(0) : sample)
        }
        return data
    }
}
