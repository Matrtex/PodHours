// macOS / visionOS 共享健康数据导入库：支持多窗口并发防误删与损坏本地备份清理。

import SwiftUI

@MainActor
final class PlatformLibrary: ObservableObject {
    struct ReportSource {
        let id = UUID()
        let stats: StatsEngine.Computed
        let anchor: Date

        init(samples: [RawSample], anchor: Date) {
            stats = StatsEngine().compute(samples: samples, countedGap: 60)
            self.anchor = anchor
        }
    }

    @Published private var imported: ReportSource?
    @Published private var health: ReportSource?
    @Published private(set) var hasCorruptedBackup = false
    @Published var showsImport = true
    @Published private(set) var busy = false
    @Published var error: String?
    private var restored = false

    var data: ReportSource? { showsImport ? imported : health }
    var importedID: UUID? { imported?.id }
    var hasImport: Bool { imported != nil }
    var hasRemovableImport: Bool { imported != nil || hasCorruptedBackup }

    func restore() async {
        guard !restored, !busy else { return }
        restored = true
        busy = true
        error = nil
        defer { busy = false }
        do {
            let result = try await Task.detached(priority: .userInitiated) {
                try HealthExport.restore().map { ReportSource(samples: $0.samples, anchor: $0.date) }
            }.value
            imported = result
            hasCorruptedBackup = false
        } catch is CancellationError {
            return
        } catch {
            // 恢复失败且本地备份文件仍存在时，暴露损坏状态以便用户一键清除，避免下次启动循环报错。
            let exists = (try? HealthExport.hasBackup()) ?? false
            hasCorruptedBackup = exists
            self.error = exists
                ? L10n.text("本地导入备份已损坏，无法读取。可点击清除损坏备份后重新导入。")
                : error.localizedDescription
        }
    }

    func importFile(_ url: URL) async {
        await run {
            try await Task.detached(priority: .userInitiated) {
                let export = try HealthExport.read(url)
                let result = ReportSource(samples: export.samples, anchor: export.date)
                try export.save()
                return result
            }.value
        } onSuccess: { result in
            imported = result
            hasCorruptedBackup = false
            showsImport = true
        }
    }

    /// 按预期报告 ID 校验后再执行删除，防止多窗口场景下过期确认框误删另一窗口新导入的数据。
    func clearImport(expectedID: UUID? = nil, removingCorruptedBackup: Bool = false) async {
        if removingCorruptedBackup {
            guard imported == nil else { return }
        } else if let expectedID {
            guard imported?.id == expectedID else { return }
        }
        await run {
            try await Task.detached { try HealthExport.remove() }.value
        } onSuccess: { _ in
            imported = nil
            hasCorruptedBackup = false
            showsImport = health == nil
        }
    }

    #if os(visionOS)
    func readHealth() async {
        await run {
            let samples = try await HealthKitReader().fetch()
            guard !samples.isEmpty else { throw HealthExport.ImportError.empty }
            return await Task.detached(priority: .userInitiated) {
                ReportSource(samples: samples, anchor: Date())
            }.value
        } onSuccess: { result in
            health = result
            showsImport = false
        }
    }
    #endif

    private func run<Value>(_ operation: () async throws -> Value,
                            onSuccess: (Value) -> Void) async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            onSuccess(try await operation())
        } catch is CancellationError {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }
}
