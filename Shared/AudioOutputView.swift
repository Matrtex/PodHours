import SwiftUI

#if os(macOS)
import CoreAudio
import CoreFoundation
#else
import AVFAudio
import Combine
#endif

struct AudioOutputView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var snapshot: AudioOutputReader.Snapshot?
    @State private var showsDirectory = false

    var body: some View {
        NavigationStack {
            List {
                switch snapshot {
                case nil:
                    ProgressView()
                case .some(.unavailable):
                    Label(L10n.text("无法读取音频输出"), systemImage: "exclamationmark.circle")
                        .foregroundStyle(.secondary)
                case .some(.outputs(let outputs)):
                    if outputs.isEmpty {
                        Label(L10n.text("暂无可用音频输出"), systemImage: "speaker.slash")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(outputs.indices, id: \.self) { index in
                        outputSection(outputs[index])
                    }
                }
                Section {
                    Button { showsDirectory = true } label: {
                        Label(L10n.text("音频设备目录"), systemImage: "books.vertical")
                    }
                }
            }
            .navigationTitle(L10n.text("当前音频输出"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(action: refresh) {
                        Label(L10n.text("刷新音频输出"), systemImage: "arrow.clockwise")
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, idealWidth: 580, minHeight: 330, idealHeight: 430)
        #else
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)) { _ in
                refresh()
        }
        #endif
        .onAppear(perform: refresh)
        .onChange(of: scenePhase) { phase in
            if phase == .active { refresh() }
        }
        .sheet(isPresented: $showsDirectory) { HeadphoneDirectoryView() }
    }

    private func outputSection(_ output: AudioOutput) -> some View {
        let product = HeadphoneCatalog.product(for: output.name)
            ?? output.modelIdentifier.flatMap { HeadphoneCatalog.product(for: $0) }
        return Section {
            Label {
                Text(output.name).font(.headline)
            } icon: {
                Image(systemName: product?.symbol ?? output.connection.symbol)
                    .foregroundStyle(Color.accentColor)
            }
            LabeledContent(L10n.text("连接类型"), value: output.connection.title)
            if let identifier = output.modelIdentifier, identifier != output.name {
                LabeledContent(L10n.text("系统型号"), value: identifier)
                    .textSelection(.enabled)
            }
            if let product {
                NavigationLink {
                    List {
                        Label(product.name, systemImage: product.symbol).font(.headline)
                        HeadphoneProductSpecifications(product: product)
                    }
                    .navigationTitle(L10n.text("产品资料"))
                } label: {
                    LabeledContent(L10n.text("目录型号"), value: product.name)
                }
            }
        }
    }

    private func refresh() {
        snapshot = AudioOutputReader.read()
    }
}

private struct AudioOutput {
    let name: String
    let modelIdentifier: String?
    let connection: Connection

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

private enum AudioOutputReader {
    enum Snapshot {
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
        return .outputs([AudioOutput(name: name, modelIdentifier: model, connection: connection(of: device))])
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
        case kAudioDeviceTransportTypeBuiltIn: return .builtIn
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
            AudioOutput(name: port.portName, modelIdentifier: nil, connection: connection(for: port.portType))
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
