// macOS / visionOS 共享健康数据导入库：支持多窗口防误删、损坏备份区分与 HealthKit 生命周期管理。

import SwiftUI

@MainActor
final class PlatformLibrary: ObservableObject {
    struct ReportSource {
        let id = UUID()
        let stats: StatsEngine.Computed
        let anchor: Date
        let coverageStart: Date?
        let fetchedAt: Date

        init(samples: [RawSample], anchor: Date, coverageStart: Date? = nil, fetchedAt: Date = Date()) {
            stats = StatsEngine().compute(samples: samples, countedGap: 60)
            self.anchor = anchor
            self.coverageStart = coverageStart
            self.fetchedAt = fetchedAt
        }
    }

    @Published private var imported: ReportSource?
    @Published private var health: ReportSource?
    @Published private(set) var hasCorruptedBackup = false
    @Published var showsImport = true
    @Published private(set) var busy = false
    @Published var error: String?
    private var restored = false
    #if os(visionOS)
    private var healthReadTask: Task<Void, Never>?
    #endif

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
            restored = false
            return
        } catch {
            let exists = (try? HealthExport.hasBackup()) ?? false
            // 仅明确属于解码/格式损坏时才标记为损坏备份，锁屏数据保护或临时读取失败绝不触发误删入口。
            let corrupted = exists && HealthExport.isCorruptedBackupError(error)
            hasCorruptedBackup = corrupted
            if !corrupted {
                restored = false
            }
            self.error = corrupted
                ? L10n.text("本地导入备份已损坏，无法读取。可点击清除损坏备份后重新导入。")
                : error.localizedDescription
        }
    }

    func importFile(_ url: URL) async {
        await run {
            try await Task.detached(priority: .userInitiated) {
                try autoreleasepool {
                    let export = try HealthExport.read(url)
                    try export.save()
                    return ReportSource(samples: export.samples, anchor: export.date)
                }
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
    func cancelHealthRead() {
        healthReadTask?.cancel()
        healthReadTask = nil
    }

    func readHealth() async {
        guard !busy else { return }
        healthReadTask?.cancel()
        busy = true
        error = nil
        let task = Task<Void, Never> { @MainActor in
            defer {
                busy = false
                healthReadTask = nil
            }
            do {
                let (samples, coverageStart) = try await HealthKitReader().fetchWithCoverage(days: 0)
                try Task.checkCancellation()
                guard !samples.isEmpty else {
                    // 授权撤回或返回空样本时必须立即清空旧健康报告，避免过期数据残留显示、导出或参与 AI 分析。
                    health = nil
                    showsImport = false
                    error = HealthExport.ImportError.empty.localizedDescription
                    return
                }
                let now = Date()
                let result = await Task.detached(priority: .userInitiated) {
                    ReportSource(samples: samples, anchor: now, coverageStart: coverageStart, fetchedAt: now)
                }.value
                guard !Task.isCancelled else { return }
                health = result
                showsImport = false
            } catch is CancellationError {
                return
            } catch {
                // 健康读取失败（含授权变更）时同步失效旧报告，杜绝旧统计被继续展示与分析。
                health = nil
                showsImport = false
                self.error = error.localizedDescription
            }
        }
        healthReadTask = task
        await task.value
    }

    /// 返回前台或跨自然日后自动刷新 HealthKit 数据，避免“近 7 天”等时间窗口停留在过期的日期锚点。
    func refreshHealthIfStale(now: Date = Date()) async {
        guard !busy, !showsImport, let current = health else { return }
        let crossedDay = !Calendar.current.isDate(current.fetchedAt, inSameDayAs: now)
        let staleInterval = now.timeIntervalSince(current.fetchedAt) >= 1800
        guard crossedDay || staleInterval else { return }
        await readHealth()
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
