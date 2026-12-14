// 当前音频输出设备信息与路由状态展示面板。

import SwiftUI

#if !os(macOS)
import AVFAudio
import Combine
#endif
#if os(iOS)
import UIKit
#endif

struct AudioOutputView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var snapshot: AudioOutputReader.Snapshot?
    @State private var showsDirectory = false
    #if os(iOS)
    @AppStorage("headphoneTools.rememberedOutputs") private var storedOutputs = Data()

    private var rememberedOutputs: [RememberedAudioOutput] {
        (try? JSONDecoder().decode([RememberedAudioOutput].self, from: storedOutputs)) ?? []
    }
    #endif

    var body: some View {
        NavigationStack {
            List {
                #if os(iOS)
                localDeviceSection
                #endif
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
                    ForEach(outputs) { outputSection($0) }
                }
                #if os(iOS)
                if case .some(.outputs(let outputs)) = snapshot,
                   outputs.contains(where: { isAirPods($0) }) {
                    AirPodsToolsSection()
                }
                findDevicesSection
                #endif
                Section {
                    NavigationLink {
                        HeadphoneChecksView()
                    } label: {
                        Label(L10n.text("耳机工具"), systemImage: "headphones")
                    }
                    Button { showsDirectory = true } label: {
                        Label(L10n.text("音频设备目录"), systemImage: "books.vertical")
                    }
                }
            }
            .navigationTitle(L10n.text("当前音频输出"))
            #if os(iOS)
            .scrollContentBackground(.hidden)
            .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
            #endif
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
            #if os(iOS)
            if output.spatialAudioSupported == true {
                Label(L10n.text("当前输出支持空间音频"), systemImage: "spatial.audio")
            }
            if canRemember(output), !rememberedOutputs.contains(where: { $0.id == output.id }) {
                Button {
                    save(rememberedOutputs + [.init(id: output.id, name: output.name, lastSeen: Date())])
                } label: {
                    Label(L10n.text("记住此音频输出"), systemImage: "plus.circle")
                }
            }
            #endif
        }
    }

    private func refresh() {
        snapshot = AudioOutputReader.read()
        #if os(iOS)
        guard case .some(.outputs(let outputs)) = snapshot else { return }
        let recorded = rememberedOutputs
        let now = Date()
        let updated = recorded.map { device in
            guard let output = outputs.first(where: { $0.id == device.id && canRemember($0) }) else { return device }
            return RememberedAudioOutput(id: device.id, name: output.name, lastSeen: now)
        }
        if updated != recorded { save(updated) }
        #endif
    }

    #if os(iOS)
    private var localDeviceSection: some View {
        Section(L10n.text("本机设备")) {
            Label(UIDevice.current.localizedModel, systemImage: UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone")
            LabeledContent(L10n.text("系统版本"), value: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
        }
    }

    private var findDevicesSection: some View {
        Section {
            Button(action: refresh) {
                Label(L10n.text("检测已记住的设备"), systemImage: "dot.radiowaves.left.and.right")
            }
            .disabled(rememberedOutputs.isEmpty)
            ForEach(rememberedOutputs) { device in
                VStack(alignment: .leading, spacing: 5) {
                    Text(device.name).font(.headline)
                    Text(detectionStatus(for: device))
                    Text(L10n.format("最近本机检测：%@", device.lastSeen.formatted(.dateTime.year().month().day().hour().minute().locale(L10n.locale))))
                }
                .font(.footnote)
                .swipeActions {
                    Button(role: .destructive) {
                        save(rememberedOutputs.filter { $0.id != device.id })
                    } label: {
                        Label(L10n.text("移除此记住的设备"), systemImage: "trash")
                    }
                }
                .contextMenu {
                    Button(role: .destructive) {
                        save(rememberedOutputs.filter { $0.id != device.id })
                    } label: {
                        Label(L10n.text("移除此记住的设备"), systemImage: "trash")
                    }
                }
            }
            Link(destination: URL(string: "https://www.icloud.com/find")!) {
                Label(L10n.text("打开 iCloud 查找设备"), systemImage: "location")
            }
            Link(destination: URL(string: "https://support.apple.com/109020")!) {
                Label(L10n.text("Apple 查找 AirPods 指南"), systemImage: "lifepreserver")
            }
        } header: {
            Text(L10n.text("查找设备"))
        } footer: {
            Text(L10n.text("本机检测仅匹配当前音频输出。地图、查找网络和耳机响铃可在 Apple「查找 → 设备」查看。"))
        }
    }

    private func detectionStatus(for device: RememberedAudioOutput) -> String {
        guard case .some(.outputs(let current)) = snapshot else { return L10n.text("无法读取音频输出") }
        return L10n.text(current.contains { $0.id == device.id } ? "当前正在输出" : "当前输出未匹配")
    }

    private func canRemember(_ output: AudioOutput) -> Bool {
        !output.id.isEmpty && output.connection == .bluetooth
    }

    private func isAirPods(_ output: AudioOutput) -> Bool {
        guard output.connection == .bluetooth else { return false }
        if let product = HeadphoneCatalog.product(for: output.name),
           product.brand == "Apple", product.name.hasPrefix("AirPods") { return true }
        return output.name.localizedCaseInsensitiveContains("AirPods")
    }

    private func save(_ devices: [RememberedAudioOutput]) {
        if let data = try? JSONEncoder().encode(devices) { storedOutputs = data }
    }
    #endif
}
