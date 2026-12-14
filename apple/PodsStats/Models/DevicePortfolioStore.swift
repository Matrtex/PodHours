// 设备组合扩展存储：退役状态、6 币种购入价格与参考价、电量历史与默认范围。

import Foundation
import SwiftUI
import WidgetKit

enum DeviceCurrency: String, CaseIterable, Identifiable, Codable {
    case cny = "CNY"
    case usd = "USD"
    case eur = "EUR"
    case jpy = "JPY"
    case cad = "CAD"
    case sgd = "SGD"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .cny: return "¥"
        case .usd: return "$"
        case .eur: return "€"
        case .jpy: return "JP¥"
        case .cad: return "C$"
        case .sgd: return "S$"
        }
    }

    var title: String {
        switch self {
        case .cny: return L10n.text("人民币 (CNY)")
        case .usd: return L10n.text("美元 (USD)")
        case .eur: return L10n.text("欧元 (EUR)")
        case .jpy: return L10n.text("日元 (JPY)")
        case .cad: return L10n.text("加元 (CAD)")
        case .sgd: return L10n.text("新加坡元 (SGD)")
        }
    }

    func formatted(_ amount: Double) -> String {
        if self == .jpy {
            return "\(symbol)\(Int(amount.rounded()).formatted(.number.locale(L10n.locale)))"
        }
        return "\(symbol)\(amount.formatted(.number.precision(.fractionLength(0...2)).locale(L10n.locale)))"
    }
}

struct DevicePriceEntry: Codable, Equatable {
    var amount: Double
    var currency: DeviceCurrency
}

struct BatteryHistoryPoint: Codable, Identifiable, Equatable {
    let timestamp: Date
    let percent: Int
    var id: TimeInterval { timestamp.timeIntervalSince1970 }
}

enum DeviceRangeChoice: String, CaseIterable, Identifiable {
    case all, week, month, quarter, year
    var id: Self { self }

    var days: Int? {
        switch self {
        case .all: return nil
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        case .year: return 365
        }
    }

    var title: String {
        switch self {
        case .all: return L10n.text("全部")
        case .week: return L10n.text("近 7 天")
        case .month: return L10n.text("近 30 天")
        case .quarter: return L10n.text("近 90 天")
        case .year: return L10n.text("近一年")
        }
    }
}

@MainActor
final class DevicePortfolioStore: ObservableObject {
    static let shared = DevicePortfolioStore()

    @Published private(set) var retiredIDs: Set<String>
    @Published private(set) var prices: [String: DevicePriceEntry]
    @Published private(set) var batteryHistory: [String: [BatteryHistoryPoint]]
    @Published var featuredDeviceID: String {
        didSet {
            UserDefaults.standard.set(featuredDeviceID, forKey: Keys.featuredDevice)
            ListeningSnapshot.saveFeaturedHeadphoneID(featuredDeviceID)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var defaultDeviceRange: DeviceRangeChoice {
        didSet { UserDefaults.standard.set(defaultDeviceRange.rawValue, forKey: Keys.defaultRange) }
    }
    @Published var overviewCharacterVariant: Int {
        didSet { UserDefaults.standard.set(overviewCharacterVariant, forKey: Keys.characterVariant) }
    }

    private enum Keys {
        static let retired = "portfolio.retiredDevices.v1"
        static let prices = "portfolio.devicePrices.v1"
        static let battery = "portfolio.batteryHistory.v1"
        static let featuredDevice = "portfolio.featuredDeviceID.v1"
        static let defaultRange = "portfolio.defaultDeviceRange.v1"
        static let characterVariant = "portfolio.overviewCharacter.v1"
    }

    private init() {
        let d = UserDefaults.standard
        retiredIDs = Set(d.stringArray(forKey: Keys.retired) ?? [])
        if let data = d.data(forKey: Keys.prices),
           let decoded = try? JSONDecoder().decode([String: DevicePriceEntry].self, from: data) {
            prices = decoded
        } else {
            prices = [:]
        }
        if let data = d.data(forKey: Keys.battery),
           let decoded = try? JSONDecoder().decode([String: [BatteryHistoryPoint]].self, from: data) {
            batteryHistory = decoded
        } else {
            batteryHistory = [:]
        }
        featuredDeviceID = d.string(forKey: Keys.featuredDevice) ?? ""
        defaultDeviceRange = DeviceRangeChoice(rawValue: d.string(forKey: Keys.defaultRange) ?? "") ?? .all
        overviewCharacterVariant = d.integer(forKey: Keys.characterVariant)
    }

    func isRetired(_ deviceID: String) -> Bool {
        retiredIDs.contains(deviceID)
    }

    func setRetired(_ retired: Bool, for deviceID: String) {
        if retired { retiredIDs.insert(deviceID) } else { retiredIDs.remove(deviceID) }
        UserDefaults.standard.set(Array(retiredIDs).sorted(), forKey: Keys.retired)
    }

    func price(for deviceID: String) -> DevicePriceEntry? {
        prices[deviceID]
    }

    func setPrice(_ entry: DevicePriceEntry?, for deviceID: String) {
        if let entry, entry.amount > 0 {
            prices[deviceID] = entry
        } else {
            prices[deviceID] = nil
        }
        if let data = try? JSONEncoder().encode(prices) {
            UserDefaults.standard.set(data, forKey: Keys.prices)
        }
    }

    /// 按 6 种币种独立汇总所有已填价耳机的总价值，保持各币种原值不混淆汇率。
    func currencyTotals(for deviceIDs: [String]) -> [(currency: DeviceCurrency, total: Double, count: Int)] {
        let idSet = Set(deviceIDs)
        var sums: [DeviceCurrency: (Double, Int)] = [:]
        for (id, entry) in prices where idSet.contains(id) && entry.amount > 0 {
            let cur = sums[entry.currency] ?? (0, 0)
            sums[entry.currency] = (cur.0 + entry.amount, cur.1 + 1)
        }
        return DeviceCurrency.allCases.compactMap { currency in
            guard let pair = sums[currency], pair.0 > 0 else { return nil }
            return (currency, pair.0, pair.1)
        }
    }

    /// 记录蓝牙电量采样点（同一设备 10 分钟内相同电量去重，每设备最多保留 48 条）。
    func recordBattery(deviceName: String, percent: Int, at date: Date = Date()) {
        let key = Self.normalizedKey(deviceName)
        guard !key.isEmpty else { return }
        var list = batteryHistory[key] ?? []
        if let last = list.last,
           last.percent == percent,
           date.timeIntervalSince(last.timestamp) < 600 {
            return
        }
        list.append(BatteryHistoryPoint(timestamp: date, percent: max(0, min(100, percent))))
        if list.count > 48 { list = Array(list.suffix(48)) }
        batteryHistory[key] = list
        if let data = try? JSONEncoder().encode(batteryHistory) {
            UserDefaults.standard.set(data, forKey: Keys.battery)
        }
    }

    func batteryPoints(for device: DeviceStats, displayName: String) -> [BatteryHistoryPoint] {
        let candidates = [displayName, device.displayName, device.model]
            .map(Self.normalizedKey)
            .filter { !$0.isEmpty }
        for candidate in candidates {
            if let direct = batteryHistory[candidate], !direct.isEmpty {
                return direct
            }
            if let matched = batteryHistory.first(where: { $0.key.contains(candidate) || candidate.contains($0.key) }),
               !matched.value.isEmpty {
                return matched.value
            }
        }
        return []
    }

    /// 常见耳机型号的官方首发参考价（人民币估算，仅作填写参考，用户可自由改写）。
    static func referencePriceCNY(for modelOrName: String) -> Double? {
        let lower = modelOrName.lowercased()
        let table: [(String, Double)] = [
            ("airpods max 2", 4399),
            ("airpods max", 3999),
            ("airpods pro 3", 1999),
            ("airpods pro 2", 1899),
            ("airpods pro", 1899),
            ("airpods 5", 1399),
            ("airpods 4 (anc)", 1399),
            ("airpods 4", 999),
            ("airpods 3", 1349),
            ("airpods 2", 999),
            ("wh-1000xm6", 3199),
            ("wh-1000xm5", 2499),
            ("wh-1000xm4", 1799),
            ("wf-1000xm5", 1999),
            ("linkbuds clip", 1199),
            ("quietcomfort ultra", 2999),
            ("quietcomfort 45", 1799),
            ("freebuds pro 4", 1499),
            ("freebuds pro 3", 1299),
            ("galaxy buds3 pro", 1499),
            ("beats studio pro", 2899),
            ("beats fit pro", 1599),
            ("moondrop blessing 3", 1999),
            ("moondrop space travel 2", 199),
            ("moondrop space travel", 149),
            ("moondrop aria 2", 499),
            ("moondrop chu ii", 99),
            ("sennheiser momentum 4", 2499),
            ("bowers & wilkins px8", 4999)
        ]
        return table.first { lower.contains($0.0) }?.1
    }

    private static func normalizedKey(_ raw: String) -> String {
        raw.replacingOccurrences(of: #"\([^)]*\)"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}
