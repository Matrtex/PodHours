import Foundation
import HealthKit

/// Reads headphone audio exposure samples straight from HealthKit —
/// the same records the Health export XML contains, no export needed.
/// Read-only: the app never writes anything to HealthKit.
final class HealthKitReader {
    static let exposureType = HKQuantityType.quantityType(forIdentifier: .headphoneAudioExposure)
    private let store = HKHealthStore()

    enum ReadError: Error {
        case unavailable
    }

    func fetch(days: Int = 0) async throws -> [RawSample] {
        try await fetchWithCoverage(days: days).samples
    }

    /// 查询结果携带本次实际使用的起点，供统计区分缺失历史和零时长。
    func fetchWithCoverage(days: Int) async throws -> (samples: [RawSample], coverageStart: Date?) {
        guard HKHealthStore.isHealthDataAvailable(), let type = Self.exposureType else {
            throw ReadError.unavailable
        }
        let readTypes: Set<HKObjectType> = [type]
        let shareTypes: Set<HKSampleType> = []
        // An error here is real (e.g. missing entitlement after a
        // re-sign stripped it) — surface it. A user *denial* is not an
        // error: it just makes the query return zero samples, by
        // HealthKit's privacy design.
        try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
        let calendar = Calendar.current
        let start = days > 0 ? calendar.date(byAdding: .day, value: 1 - days, to: calendar.startOfDay(for: Date())) : nil
        let predicate = start.map { HKQuery.predicateForSamples(withStart: $0, end: nil, options: []) }
        var anchor: HKQueryAnchor?
        var saved: [UUID: RawSample] = [:]
        let pageSize = 5000
        while true {
            try Task.checkCancellation()
            let page = try await page(type, predicate: predicate, anchor: anchor, limit: pageSize)
            if page.added.isEmpty && page.deleted.isEmpty { break }
            anchor = page.anchor
            for (id, row) in page.added { saved[id] = row }
            for id in page.deleted { saved[id] = nil }
        }
        return (Array(saved.values), start)
    }

    private struct Page {
        let added: [(UUID, RawSample)]
        let deleted: [UUID]
        let anchor: HKQueryAnchor?
    }

    private func page(_ type: HKQuantityType, predicate: NSPredicate?, anchor: HKQueryAnchor?, limit: Int) async throws -> Page {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKAnchoredObjectQuery(type: type, predicate: predicate, anchor: anchor, limit: limit) {
                _, samples, deleted, next, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                let unit = HKUnit.decibelAWeightedSoundPressureLevel()
                let rows = (samples as? [HKQuantitySample] ?? []).map { s in
                    (s.uuid, RawSample(
                        start: s.startDate.timeIntervalSince1970,
                        end: s.endDate.timeIntervalSince1970,
                        db: (s.quantity.doubleValue(for: unit) * 10).rounded() / 10,
                        name: s.device?.name ?? "",
                        mfr: s.device?.manufacturer ?? "",
                        model: s.device?.model ?? "",
                        lid: s.device?.localIdentifier ?? "",
                        sourceName: s.sourceRevision.source.name
                    ))
                }
                continuation.resume(returning: Page(added: rows, deleted: (deleted ?? []).map(\.uuid), anchor: next))
            }
            store.execute(query)
        }
    }
}
