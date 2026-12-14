// 当前系统音频输出路由读取器（兼容 iOS / macOS / visionOS）。

import Foundation

#if os(macOS)
import CoreAudio
import CoreFoundation
#else
import AVFAudio
#endif

struct AudioOutput: Identifiable, Equatable {
    let id: String
    let name: String
    let modelIdentifier: String?
    let connection: Connection
    let spatialAudioSupported: Bool?

    enum Connection: String {
        case builtIn = "系统内置"
        case headphones = "有线耳机"
        case bluetooth = "蓝牙"
        case airPlay = "AirPlay"
        case hdmi = "HDMI"
        case displayPort = "DisplayPort"
        case usb = "USB"
        case car = "车载音频"
        case line = "线路输出"
        case digital = "数字音频"
        case virtual = "虚拟输出"
        case aggregate = "聚合音频"
        case unknown = "未知连接"

        var title: String { L10n.text(rawValue) }

        var symbol: String {
            switch self {
            case .headphones: return "headphones"
            case .airPlay: return "airplayaudio"
            case .hdmi, .displayPort: return "display"
            case .car: return "car"
            default: return "speaker.wave.2"
            }
        }
    }
}

enum AudioOutputReader {
    enum Snapshot: Equatable {
        case outputs([AudioOutput])
        case unavailable
    }

    #if os(macOS)
    static func read() -> Snapshot {
        var address = property(kAudioHardwarePropertyDefaultOutputDevice)
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        guard status == noErr else { return .unavailable }
        guard device != AudioObjectID(kAudioObjectUnknown) else { return .outputs([]) }

        let name = stringProperty(kAudioObjectPropertyName, of: device) ?? L10n.text("音频输出")
        let model = stringProperty(kAudioObjectPropertyModelName, of: device)
            ?? stringProperty(kAudioDevicePropertyModelUID, of: device)
        let uid = stringProperty(kAudioDevicePropertyDeviceUID, of: device) ?? String(device)
        return .outputs([AudioOutput(id: uid, name: name, modelIdentifier: model,
                                     connection: connection(of: device), spatialAudioSupported: nil)])
    }

    private static func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func stringProperty(_ selector: AudioObjectPropertySelector, of device: AudioObjectID) -> String? {
        var address = property(selector)
        guard AudioObjectHasProperty(device, &address) else { return nil }
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var value: Unmanaged<CFString>?
        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value)
        guard status == noErr, let value else { return nil }
        // HAL 将 CFString 的所有权移交给读取方。
        let text = (value.takeRetainedValue() as String).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private static func connection(of device: AudioObjectID) -> AudioOutput.Connection {
        var address = property(kAudioDevicePropertyTransportType)
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &transport) == noErr else { return .unknown }
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn:
            var jack = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyJackIsConnected,
                mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
            var connected: UInt32 = 0
            var jackSize = UInt32(MemoryLayout<UInt32>.size)
            if AudioObjectHasProperty(device, &jack),
               AudioObjectGetPropertyData(device, &jack, 0, nil, &jackSize, &connected) == noErr, connected != 0 {
                return .headphones
            }
            return .builtIn
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: return .bluetooth
        case kAudioDeviceTransportTypeAirPlay: return .airPlay
        case kAudioDeviceTransportTypeHDMI: return .hdmi
        case kAudioDeviceTransportTypeDisplayPort: return .displayPort
        case kAudioDeviceTransportTypeUSB: return .usb
        case kAudioDeviceTransportTypeThunderbolt, kAudioDeviceTransportTypeFireWire: return .digital
        case kAudioDeviceTransportTypeVirtual: return .virtual
        case kAudioDeviceTransportTypeAggregate: return .aggregate
        default: return .unknown
        }
    }
    #else
    static func read() -> Snapshot {
        // 仅观察系统报告的输出路由，保持原有音频会话状态。
        .outputs(AVAudioSession.sharedInstance().currentRoute.outputs.map { port in
            AudioOutput(id: port.uid, name: port.portName, modelIdentifier: nil,
                        connection: connection(for: port.portType), spatialAudioSupported: port.isSpatialAudioEnabled)
        })
    }

    private static func connection(for port: AVAudioSession.Port) -> AudioOutput.Connection {
        switch port {
        case .builtInSpeaker, .builtInReceiver: return .builtIn
        case .headphones: return .headphones
        case .bluetoothA2DP, .bluetoothHFP, .bluetoothLE: return .bluetooth
        case .airPlay: return .airPlay
        case .HDMI: return .hdmi
        case .displayPort: return .displayPort
        case .usbAudio: return .usb
        case .carAudio: return .car
        case .lineOut: return .line
        default: return .unknown
        }
    }
    #endif
}
