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
    @Published var showsImport = true
    @Published private(set) var busy = false
    @Published var error: String?
    private var restored = false

    var data: ReportSource? { showsImport ? imported : health }
    var hasImport: Bool { imported != nil }

    func restore() async {
        guard !restored, !busy else { return }
        restored = true
        await run {
            try await Task.detached(priority: .userInitiated) {
                try HealthExport.restore().map { ReportSource(samples: $0.samples, anchor: $0.date) }
            }.value
        } onSuccess: { result in
            imported = result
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
            showsImport = true
        }
    }

    func clearImport() async {
        await run {
            try await Task.detached { try HealthExport.remove() }.value
        } onSuccess: { _ in
            imported = nil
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
