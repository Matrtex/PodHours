// Apple HealthKit 耳机音频暴露只读查询器：支持实时取消与有限历史授权范围探测。

import Foundation
import HealthKit
import ObjectiveC

/// 直接从 Apple HealthKit 只读拉取耳机音频暴露样本，无需手动导出 XML。
/// 本类严格只读，绝不向 HealthKit 写入任何数据。
final class HealthKitReader {
    static let exposureType = HKQuantityType.quantityType(forIdentifier: .headphoneAudioExposure)
    private let store = HKHealthStore()

    enum ReadError: Error {
        case unavailable
    }

    func fetch(days: Int = 0) async throws -> [RawSample] {
        try await fetchWithCoverage(days: days).samples
    }

    /// 查询结果携带本次实际授权与请求共同决定的有效起点，供统计区分未授权历史和零时长。
    func fetchWithCoverage(days: Int) async throws -> (samples: [RawSample], coverageStart: Date?) {
        guard HKHealthStore.isHealthDataAvailable(), let type = Self.exposureType else {
            throw ReadError.unavailable
        }
        try Task.checkCancellation()
        let readTypes: Set<HKObjectType> = [type]
        let shareTypes: Set<HKSampleType> = []
        // 此处抛出的异常属于真实配置错误（如重签丢失 HealthKit Entitlement）；
        // 按 HealthKit 隐私机制，用户拒绝授权不会报错，只会返回空样本集合。
        try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
        try Task.checkCancellation()
        let calendar = Calendar.current
        let requestedStart = days > 0 ? calendar.date(byAdding: .day, value: 1 - days, to: calendar.startOfDay(for: Date())) : nil
        let authorizedStart = await earliestAuthorizedDate(for: type)
        try Task.checkCancellation()
        let coverageStart: Date?
        switch (requestedStart, authorizedStart) {
        case let (req?, auth?):
            coverageStart = max(req, auth)
        case let (req?, nil):
            coverageStart = req
        case let (nil, auth?):
            coverageStart = auth
        case (nil, nil):
            coverageStart = nil
        }
        let predicate = requestedStart.map { HKQuery.predicateForSamples(withStart: $0, end: nil, options: []) }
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
        return (Array(saved.values), coverageStart)
    }

    /// 兼容 visionOS 27+ / iOS 26+ 有限历史授权：通过运行时探测读取最早授权时间，保持旧 SDK 零编译依赖。
    private func earliestAuthorizedDate(for type: HKObjectType) async -> Date? {
        let candidates = [
            Selector(("getEarliestAuthorizedSampleDateForTypes:completion:")),
            Selector(("getEarliestAuthorizedSampleDateFor:completion:"))
        ]
        guard let selector = candidates.first(where: { store.responds(to: $0) }),
              let method = class_getInstanceMethod(object_getClass(store), selector) else {
            return nil
        }
        typealias CompletionBlock = @convention(block) (NSDictionary?, NSError?) -> Void
        typealias MethodIMP = @convention(c) (AnyObject, Selector, NSSet, CompletionBlock) -> Void
        let imp = unsafeBitCast(method_getImplementation(method), to: MethodIMP.self)
        let types = NSSet(object: type)
        return await withCheckedContinuation { continuation in
            let gate = OnceGate()
            let completion: CompletionBlock = { keyedDates, _ in
                guard gate.claim() else { return }
                continuation.resume(returning: keyedDates?[type] as? Date)
            }
            imp(store, selector, types, completion)
        }
    }

    private struct Page {
        let added: [(UUID, RawSample)]
        let deleted: [UUID]
        let anchor: HKQueryAnchor?
    }

    /// 线程安全的单次恢复门禁，兼容 iOS 15+ / watchOS 10+ / visionOS 1+。
    private final class OnceGate: @unchecked Sendable {
        private let lock = NSLock()
        private var done = false

        func claim() -> Bool {
            lock.lock()
            defer { lock.unlock() }
            if done { return false }
            done = true
            return true
        }
    }

    /// 线程安全维护在途 HKQuery 与 continuation，确保任务取消时立即停止底层查询且严格只恢复一次。
    private final class QueryCancelBridge: @unchecked Sendable {
        private let lock = NSLock()
        private var query: HKQuery?
        private var continuation: CheckedContinuation<Page, Error>?
        private var cancelled = false

        func attach(query: HKQuery, continuation: CheckedContinuation<Page, Error>) -> Bool {
            lock.lock()
            if cancelled {
                lock.unlock()
                continuation.resume(throwing: CancellationError())
                return false
            }
            self.query = query
            self.continuation = continuation
            lock.unlock()
            return true
        }

        func finish(returning page: Page) {
            let cont = takeContinuation()
            cont?.resume(returning: page)
        }

        func finish(throwing error: Error) {
            let cont = takeContinuation()
            cont?.resume(throwing: error)
        }

        func cancel(on store: HKHealthStore) {
            lock.lock()
            cancelled = true
            let activeQuery = query
            let activeCont = continuation
            query = nil
            continuation = nil
            lock.unlock()
            if let activeQuery {
                store.stop(activeQuery)
            }
            activeCont?.resume(throwing: CancellationError())
        }

        private func takeContinuation() -> CheckedContinuation<Page, Error>? {
            lock.lock()
            defer { lock.unlock() }
            let active = continuation
            continuation = nil
            query = nil
            return active
        }
    }

    private func page(_ type: HKQuantityType, predicate: NSPredicate?, anchor: HKQueryAnchor?, limit: Int) async throws -> Page {
        let bridge = QueryCancelBridge()
        let activeStore = store
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let query = HKAnchoredObjectQuery(type: type, predicate: predicate, anchor: anchor, limit: limit) {
                    _, samples, deleted, next, error in
                    if let error = error {
                        bridge.finish(throwing: error)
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
                    bridge.finish(returning: Page(added: rows, deleted: (deleted ?? []).map(\.uuid), anchor: next))
                }
                if bridge.attach(query: query, continuation: continuation) {
                    activeStore.execute(query)
                }
            }
        } onCancel: {
            bridge.cancel(on: activeStore)
        }
    }
}
