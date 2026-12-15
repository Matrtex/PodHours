// 前台低功耗蓝牙标准电池服务 (0x180F) 实时电量读取器。

import AVFoundation
import CoreBluetooth
import Foundation
import SwiftUI

/// 音频输出路由与标准 BLE 电池信息监听器：
/// 严格遵守系统权限规范，仅读取能明确匹配当前音频路由的蓝牙外设 GATT Battery Service (0x180F)，绝不将其他无关外设的电量张冠李戴，切换设备时立即清空旧读数。
@MainActor
final class AudioRouteBatteryMonitor: NSObject, ObservableObject {
    static let shared = AudioRouteBatteryMonitor()

    @Published private(set) var activeDeviceName: String?
    @Published private(set) var activePortSummary: String = ""
    @Published private(set) var isBluetoothAudio = false
    /// 当前外接耳机接入时刻，用于「正在佩戴」卡片实时计时。
    @Published private(set) var activeSessionStartedAt: Date?
    /// 若与当前输出路由匹配的蓝牙设备支持标准 GATT 0x180F Battery Service，存储真实电量百分比 (0...100)；未匹配或私有协议设备保持为 nil。
    @Published private(set) var standardBatteryPercent: Int?

    private var routeObserver: NSObjectProtocol?
    private var central: CBCentralManager?
    private var trackedPeripheral: CBPeripheral?
    private var queryTimeoutTask: Task<Void, Never>?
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
        let previousName = activeDeviceName
        let previousBluetooth = isBluetoothAudio
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs

        let nextName: String?
        let nextBluetooth: Bool
        let nextSummary: String

        if let external = outputs.first(where: { $0.portType != .builtInSpeaker && $0.portType != .builtInReceiver }) {
            nextName = external.portName
            nextBluetooth = [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE].contains(external.portType)
            nextSummary = Self.portLabel(external.portType)
        } else {
            nextName = nil
            nextBluetooth = false
            nextSummary = L10n.text("设备扬声器")
        }

        activeDeviceName = nextName
        isBluetoothAudio = nextBluetooth
        activePortSummary = nextSummary

        if nextName == nil {
            activeSessionStartedAt = nil
        } else if previousName != nextName || activeSessionStartedAt == nil {
            activeSessionStartedAt = Date()
        }

        // 切换输出设备或退出蓝牙音频时立即清空旧读数并断开先前的 GATT 连接，杜绝残留上一副设备的电量。
        if previousName != nextName || previousBluetooth != nextBluetooth || !nextBluetooth {
            clearTrackedBattery()
        }
    }

    /// 仅当用户在蓝牙开启状态主动刷新或打开设备详情时才触发一次轻量 GATT 查询，避免后台循环扫描耗电。
    func queryStandardBLEBatteryIfAuthorized() {
        refreshRoute()
        guard isBluetoothAudio, activeDeviceName != nil else {
            clearTrackedBattery()
            return
        }
        // 每次主动刷新先重置旧读数，只保留本次真实命中的匹配设备电量。
        standardBatteryPercent = nil
        if central == nil {
            central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        } else if central?.state == .poweredOn {
            readConnectedGATTPeripherals()
        }
    }

    private func clearTrackedBattery() {
        queryTimeoutTask?.cancel()
        queryTimeoutTask = nil
        standardBatteryPercent = nil
        if let tracked = trackedPeripheral {
            tracked.delegate = nil
            central?.cancelPeripheralConnection(tracked)
            trackedPeripheral = nil
        }
    }

    private func disconnectAndCleanup(_ peripheral: CBPeripheral, logFailure: String? = nil) {
        if trackedPeripheral?.identifier == peripheral.identifier {
            queryTimeoutTask?.cancel()
            queryTimeoutTask = nil
            trackedPeripheral = nil
        }
        peripheral.delegate = nil
        central?.cancelPeripheralConnection(peripheral)
        if let logFailure {
            DiagnosticsLogger.shared.record(.warn, category: "AudioBLE", logFailure)
        }
    }

    private func scheduleQueryTimeout(for peripheral: CBPeripheral) {
        queryTimeoutTask?.cancel()
        let targetID = peripheral.identifier
        queryTimeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self,
                  let current = self.trackedPeripheral, current.identifier == targetID else { return }
            self.disconnectAndCleanup(current, logFailure: "标准 BLE 电量读取超时，已释放连接")
        }
    }

    private func matchesActiveRoute(_ peripheral: CBPeripheral) -> Bool {
        guard isBluetoothAudio,
              let routeName = Self.normalizedName(activeDeviceName),
              let peripheralName = Self.normalizedName(peripheral.name),
              !routeName.isEmpty,
              !peripheralName.isEmpty else {
            return false
        }
        return peripheralName == routeName
            || peripheralName.contains(routeName)
            || routeName.contains(peripheralName)
    }

    private static func normalizedName(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let stripped = raw
            .replacingOccurrences(of: #"\([^)]*\)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return stripped.isEmpty ? raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() : stripped
    }

    private func readConnectedGATTPeripherals() {
        guard let central, central.state == .poweredOn else {
            clearTrackedBattery()
            return
        }
        let connected = central.retrieveConnectedPeripherals(withServices: [batteryServiceUUID])
        // 仅允许匹配当前输出路由的外设，找不到匹配设备时保持 nil，绝不借用 connected.first 充数。
        if let target = connected.first(where: { matchesActiveRoute($0) }) {
            if let old = trackedPeripheral, old.identifier != target.identifier {
                old.delegate = nil
                central.cancelPeripheralConnection(old)
            }
            trackedPeripheral = target
            target.delegate = self
            scheduleQueryTimeout(for: target)
            central.connect(target, options: nil)
        } else {
            clearTrackedBattery()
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
                if isBluetoothAudio { readConnectedGATTPeripherals() }
            } else {
                clearTrackedBattery()
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            guard trackedPeripheral?.identifier == peripheral.identifier, matchesActiveRoute(peripheral) else {
                disconnectAndCleanup(peripheral)
                return
            }
            peripheral.discoverServices([batteryServiceUUID])
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        let message = error?.localizedDescription ?? "未知原因"
        Task { @MainActor in
            disconnectAndCleanup(peripheral, logFailure: "标准 BLE 耳机连接失败：\(message)")
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            if trackedPeripheral?.identifier == peripheral.identifier {
                queryTimeoutTask?.cancel()
                queryTimeoutTask = nil
                trackedPeripheral = nil
            }
            peripheral.delegate = nil
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil, let service = peripheral.services?.first(where: { $0.uuid == CBUUID(string: "180F") }) else {
            let reason = error?.localizedDescription ?? "未发现标准电池服务 (0x180F)"
            Task { @MainActor in
                self.disconnectAndCleanup(peripheral, logFailure: "BLE 服务发现失败：\(reason)")
            }
            return
        }
        peripheral.discoverCharacteristics([CBUUID(string: "2A19")], for: service)
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil,
              let levelChar = service.characteristics?.first(where: { $0.uuid == CBUUID(string: "2A19") }) else {
            let reason = error?.localizedDescription ?? "未发现电量特征 (0x2A19)"
            Task { @MainActor in
                self.disconnectAndCleanup(peripheral, logFailure: "BLE 特征发现失败：\(reason)")
            }
            return
        }
        peripheral.readValue(for: levelChar)
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, characteristic.uuid == CBUUID(string: "2A19"),
              let byte = characteristic.value?.first else {
            let reason = error?.localizedDescription ?? "电量数据为空"
            Task { @MainActor in
                self.disconnectAndCleanup(peripheral, logFailure: "BLE 电量读取失败：\(reason)")
            }
            return
        }
        let percent = max(0, min(100, Int(byte)))
        Task { @MainActor in
            // 仅当回传结果仍对应当前正在追踪且与当前路由匹配的蓝牙耳机时才写入，读取完成后断开轻量 GATT 连接以省电。
            guard self.trackedPeripheral?.identifier == peripheral.identifier, self.matchesActiveRoute(peripheral) else {
                self.disconnectAndCleanup(peripheral)
                return
            }
            self.standardBatteryPercent = percent
            if let deviceName = self.activeDeviceName {
                DevicePortfolioStore.shared.recordBattery(deviceName: deviceName, percent: percent)
            }
            DiagnosticsLogger.shared.record(.info, category: "AudioBLE", "读取标准 BLE 耳机电量：\(percent)%")
            self.disconnectAndCleanup(peripheral)
        }
    }
}
