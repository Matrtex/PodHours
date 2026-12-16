// 降噪对比、耳塞贴合与清洁扫频实用检测视图。

import SwiftUI

#if !os(macOS)
import AVFAudio
import Combine
#endif

@MainActor
struct HeadphoneChecksView: View {
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section(localized("基础自检与护理")) {
                testLink("降噪对比", symbol: "waveform", tool: .noise)
                testLink("耳塞贴合自评", symbol: "ear", tool: .fit)
                testLink("耳机除尘护理", symbol: "sparkles", tool: .care)
            }
            #if !os(watchOS)
            Section(localized("听音实验室与趣味玩法")) {
                NavigationLink {
                    HearingLimitLabView()
                } label: {
                    Label(localized("听力极限与听觉年龄"), systemImage: "waveform.path.ecg")
                }
                NavigationLink {
                    SpatialBlindTestView()
                } label: {
                    Label(localized("360° 空间声场盲测"), systemImage: "dot.radiowaves.left.and.right")
                }
                NavigationLink {
                    WinterSoundscapeView()
                } label: {
                    Label(localized("冬日音景混音器"), systemImage: "snowflake")
                }
                NavigationLink {
                    WHOBudgetCalculatorView()
                } label: {
                    Label(localized("WHO 安全聆听预算"), systemImage: "shield.lefthalf.filled")
                }
            }
            #endif
        }
        .navigationTitle(localized("耳机工具"))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
    }

    private func testLink(_ title: String, symbol: String, tool: HeadphoneCheckView.Tool) -> some View {
        NavigationLink {
            HeadphoneCheckView(tool: tool)
        } label: {
            Label(localized(title), systemImage: symbol)
        }
    }

    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }
}

@MainActor
private struct HeadphoneCheckView: View {
    enum Tool {
        case noise, fit, care
    }

    private enum FitRating: String, CaseIterable {
        case untested = "未检查"
        case secure = "贴合稳固"
        case adjust = "调整后重试"
    }

    let tool: Tool
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var audio = HeadphoneSamplePlayer()
    @State private var originalNoise: Int?
    @State private var reducedNoise: Int?
    @State private var leftFit = FitRating.untested
    @State private var rightFit = FitRating.untested
    @State private var cleaned: Set<String> = []
    @State private var removedHeadphones = false
    @AppStorage("headphoneTools.lastCare") private var lastCare = 0.0

    private let careSteps = [
        "取下耳机并与充电线断开",
        "按厂商说明清洁外壳、耳塞和网罩",
        "确认完全干燥后再使用或充电"
    ]

    var body: some View {
        List {
            switch tool {
            case .noise: noiseCheck
            case .fit: fitCheck
            case .care: careCheck
            }
        }
        .navigationTitle(localized(title))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
        .onDisappear { audio.stop() }
        .onChange(of: originalNoise) { _ in reducedNoise = nil }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                audio.stop()
                removedHeadphones = false
            }
        }
        #if !os(macOS)
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)) { notification in
                guard let raw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                      let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return }
                // 任意音频输出设备切换（新设备接入、旧设备断开、手动切输出等）均停止扫频并要求重新确认耳机已取下。
                switch reason {
                case .oldDeviceUnavailable, .newDeviceAvailable, .override,
                     .routeConfigurationChange, .wakeFromSleep, .noSuitableRouteForCategory:
                    audio.stop()
                    removedHeadphones = false
                default:
                    break
                }
            }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: RunLoop.main)) { notification in
                let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                if type == AVAudioSession.InterruptionType.began.rawValue {
                    audio.stop()
                    removedHeadphones = false
                }
            }
        #endif
    }

    private var title: String {
        switch tool {
        case .noise: return "降噪对比"
        case .fit: return "耳塞贴合自评"
        case .care: return "耳机除尘护理"
        }
    }

    @ViewBuilder
    private var noiseCheck: some View {
        Text(localized("在声音稳定的安全环境中，用耳机或系统关闭和开启降噪，分别为噪声打分。0 表示听不到，10 表示很明显。"))
            .foregroundStyle(.secondary)
        ratingPicker("降噪关闭", selection: $originalNoise)
        ratingPicker("降噪开启", selection: $reducedNoise)
            .disabled(originalNoise == nil)
        if let originalNoise, let reducedNoise {
            Section {
                let comparison = originalNoise > reducedNoise ? "开降噪后更安静"
                    : originalNoise == reducedNoise ? "两次评分相同" : "开降噪后评分更高"
                Label(localized(comparison), systemImage: "checkmark.circle")
                Text(localized("评分反映个人听感，未使用麦克风测量分贝。"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button(localized("重新对比")) {
                    self.originalNoise = nil
                    self.reducedNoise = nil
                }
            }
        }
    }

    private func ratingPicker(_ title: String, selection: Binding<Int?>) -> some View {
        Picker(localized(title), selection: selection) {
            Text(localized("未评分")).tag(nil as Int?)
            ForEach(0...10, id: \.self) { value in
                Text(value.formatted(.number.locale(locale))).tag(Optional(value))
            }
        }
    }

    @ViewBuilder
    private var fitCheck: some View {
        Text(localized("将系统音量调低。分别试听左右声道，边听边微调佩戴位置，再选出各侧的结果。此处记录个人感受。"))
            .foregroundStyle(.secondary)
        Section {
            playButton(.left)
            fitPicker("左耳贴合", selection: $leftFit)
        }
        Section {
            playButton(.right)
            fitPicker("右耳贴合", selection: $rightFit)
        }
        if leftFit != .untested, rightFit != .untested {
            Section {
                Text(localized(leftFit == .secure && rightFit == .secure
                    ? "两侧均已标记稳固。"
                    : "取下需要调整的一侧，换一个尺寸或调整佩戴角度后重试。"))
                Button(localized("重新检查贴合")) {
                    leftFit = .untested
                    rightFit = .untested
                }
            }
        }
        playbackStatus
    }

    private func fitPicker(_ title: String, selection: Binding<FitRating>) -> some View {
        Picker(localized(title), selection: selection) {
            ForEach(FitRating.allCases, id: \.self) { value in
                Text(localized(value.rawValue)).tag(value)
            }
        }
    }

    @ViewBuilder
    private var careCheck: some View {
        Text(localized("先核对该型号的清洁说明。避免把灰尘推入网罩，也不要用尖物探入网孔。"))
            .foregroundStyle(.secondary)
        Section {
            ForEach(careSteps, id: \.self) { step in
                Toggle(localized(step), isOn: Binding(get: { cleaned.contains(step) }, set: { complete in
                    if complete { cleaned.insert(step) } else { cleaned.remove(step) }
                }))
            }
            Button {
                lastCare = Date().timeIntervalSince1970
                cleaned.removeAll()
            } label: {
                Label(localized("记录本次护理"), systemImage: "checkmark.circle")
            }
            .disabled(cleaned.count != careSteps.count)

            if lastCare > 0 {
                Text(localized("上次护理"))
                Text(Date(timeIntervalSince1970: lastCare).formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button(role: .destructive) {
                    lastCare = 0
                } label: {
                    Label(localized("清除护理记录"), systemImage: "trash")
                }
            }
        }
        Section(localized("取下后轻柔扫频")) {
            Text(localized("将耳机取下并调低系统音量。短扫频只用来检查发声，无法确认除尘效果。"))
                .font(.footnote)
                .foregroundStyle(.secondary)
            Toggle(localized("耳机已取下"), isOn: $removedHeadphones)
                .onChange(of: removedHeadphones) { removed in
                    if !removed, audio.channel == .sweep { audio.stop() }
                }
            playButton(.sweep)
                .disabled(!removedHeadphones)
        }
        Section(localized("清洁后复听")) {
            Text(localized("确认干燥后再佩戴，调低系统音量并分别试听两侧。"))
                .font(.footnote)
                .foregroundStyle(.secondary)
            playButton(.left)
            playButton(.right)
            playbackStatus
        }
    }

    private func playButton(_ channel: HeadphoneSamplePlayer.Channel) -> some View {
        Button {
            if audio.channel == channel {
                audio.stop()
            } else {
                audio.play(channel)
            }
        } label: {
            let playing = audio.channel == channel
            Label(localized(playing ? "停止试听" : playbackTitle(channel)),
                  systemImage: playing ? "stop.circle" : "speaker.wave.2")
        }
        .disabled(audio.channel != nil && audio.channel != channel)
        .accessibilityAddTraits(audio.channel == channel ? .isSelected : [])
    }

    private func playbackTitle(_ channel: HeadphoneSamplePlayer.Channel) -> String {
        switch channel {
        case .left: return "试听左声道"
        case .right: return "试听右声道"
        case .sweep: return "播放短扫频"
        }
    }

    @ViewBuilder
    private var playbackStatus: some View {
        if let failure = audio.failure {
            Label(localized(failure), systemImage: "exclamationmark.circle")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func localized(_ key: String) -> String { L10n.text(key, language: locale.identifier) }
}
