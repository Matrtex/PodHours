import AVFoundation
import CoreBluetooth
import Foundation
import SwiftUI

/// 音频输出路由与标准 BLE 电池信息监听器：
/// 严格遵守系统权限规范，只读取系统当前真实路由设备及支持 GATT Battery Service (0x180F) 的真实电量，绝不伪造百分比。
@MainActor
final class AudioRouteBatteryMonitor: NSObject, ObservableObject {
    static let shared = AudioRouteBatteryMonitor()

    @Published private(set) var activeDeviceName: String?
    @Published private(set) var activePortSummary: String = ""
    @Published private(set) var isBluetoothAudio = false
    /// 若已连接外设支持标准 GATT 0x180F Battery Service，存储真实电量百分比 (0...100)；私有协议 AirPods 保持为 nil。
    @Published private(set) var standardBatteryPercent: Int?

    private var routeObserver: NSObjectProtocol?
    private var central: CBCentralManager?
    private var trackedPeripheral: CBPeripheral?
    private let batteryServiceUUID = CBUUID(string: "180F")
    private let batteryLevelCharUUID = CBUUID(string: "2A19")

    private override init() {
        super.init()
        refreshRoute()
        routeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshRoute()
            }
        }
    }

    deinit {
        if let routeObserver { NotificationCenter.default.removeObserver(routeObserver) }
    }

    func refreshRoute() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        if let external = outputs.first(where: { $0.portType != .builtInSpeaker && $0.portType != .builtInReceiver }) {
            activeDeviceName = external.portName
            isBluetoothAudio = [
                .bluetoothA2DP, .bluetoothHFP, .bluetoothLE
            ].contains(external.portType)
            activePortSummary = Self.portLabel(external.portType)
        } else {
            activeDeviceName = nil
            isBluetoothAudio = false
            activePortSummary = L10n.text("设备扬声器")
        }
    }

    /// 仅当用户在蓝牙开启状态主动刷新或打开设备详情时才触发一次轻量 GATT 查询，避免后台循环扫描耗电。
    func queryStandardBLEBatteryIfAuthorized() {
        refreshRoute()
        guard isBluetoothAudio else {
            standardBatteryPercent = nil
            return
        }
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        } else if central?.state == .poweredOn {
            readConnectedGATTPeripherals()
        }
    }

    private func readConnectedGATTPeripherals() {
        guard let central, central.state == .poweredOn else { return }
        let connected = central.retrieveConnectedPeripherals(withServices: [batteryServiceUUID])
        if let target = connected.first(where: { peripheral in
            guard let name = activeDeviceName, let pName = peripheral.name else { return false }
            return pName.localizedCaseInsensitiveContains(name) || name.localizedCaseInsensitiveContains(pName)
        }) ?? connected.first {
            trackedPeripheral = target
            target.delegate = self
            central.connect(target, options: nil)
        } else {
            standardBatteryPercent = nil
        }
    }

    private static func portLabel(_ port: AVAudioSession.Port) -> String {
        switch port {
        case .bluetoothA2DP, .bluetoothHFP, .bluetoothLE: return L10n.text("蓝牙音频")
        case .headphones, .headsetMic: return L10n.text("有线耳机")
        case .usbAudio: return L10n.text("USB 音频")
        case .airPlay: return "AirPlay"
        case .carAudio: return L10n.text("车载音频")
        default: return L10n.text("外接音频")
        }
    }
}

extension AudioRouteBatteryMonitor: CBCentralManagerDelegate, CBPeripheralDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            if central.state == .poweredOn {
                readConnectedGATTPeripherals()
            } else {
                standardBatteryPercent = nil
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([CBUUID(string: "180F")])
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == CBUUID(string: "180F") }) else { return }
        peripheral.discoverCharacteristics([CBUUID(string: "2A19")], for: service)
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let levelChar = service.characteristics?.first(where: { $0.uuid == CBUUID(string: "2A19") }) else { return }
        peripheral.readValue(for: levelChar)
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.uuid == CBUUID(string: "2A19"),
              let byte = characteristic.value?.first else { return }
        let percent = max(0, min(100, Int(byte)))
        Task { @MainActor in
            self.standardBatteryPercent = percent
            DiagnosticsLogger.shared.record(.info, category: "AudioBLE", "读取标准 BLE 耳机电量：\(percent)%")
        }
    }
}
