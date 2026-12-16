import Foundation

// 统计引擎独立回归校验脚本，与 Web/Python 端使用同一组合成测试向量。
// CI 运行方式：swiftc -O apple/PodsStats/Models/Stats.swift apple/Tests/StatsCheck/main.swift -o statscheck

var failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String = "") {
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
    if !ok { failures += 1 }
}
func approx(_ a: Double, _ b: Double, tol: Double = 0.5) -> Bool { abs(a - b) <= tol }

var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
func ts(_ d: Int, _ h: Int, _ mi: Int = 0, _ s: Int = 0) -> TimeInterval {
    var c = DateComponents()
    c.year = 2024; c.month = 1; c.day = d; c.hour = h; c.minute = mi; c.second = s
    return cal.date(from: c)!.timeIntervalSince1970
}
func sample(_ s: TimeInterval, _ e: TimeInterval, _ db: Double,
            name: String, model: String, lid: String) -> RawSample {
    RawSample(start: s, end: e, db: db, name: name, mfr: "Apple Inc.", model: model, lid: lid)
}

let airPodsName = "AirPods Pro", airPodsModel = "0x2014"
let samples: [RawSample] = [
    sample(ts(1, 10), ts(1, 11), 70, name: airPodsName, model: airPodsModel, lid: "AAAA"),
    sample(ts(1, 10), ts(1, 11), 70, name: airPodsName, model: airPodsModel, lid: "AAAA"), // 重复样本去重
    sample(ts(1, 10, 30), ts(1, 11, 30), 80, name: airPodsName, model: airPodsModel, lid: "AAAA"),
    sample(ts(1, 11, 30, 30), ts(1, 12), 60, name: airPodsName, model: airPodsModel, lid: "AAAA"),
    sample(ts(3, 9), ts(3, 9, 0, 30), 90, name: airPodsName, model: airPodsModel, lid: "AAAA"), // 短时高音量片段
    sample(ts(2, 20), ts(2, 21), 75, name: airPodsName, model: airPodsModel, lid: "CCCC"), // 同设备不同本地标识
    sample(ts(5, 8), ts(5, 8, 20), 65, name: "EarPods", model: "0x2002", lid: "DDDD"),
]

let engine = StatsEngine(timeZone: TimeZone(secondsFromGMT: 8 * 3600)!)
let computed = engine.compute(samples: samples)
let devices = computed.devices
let combined = computed.combined
let library = combined.library

check("device count == 2", devices.count == 2, "got \(devices.count)")
let airpods = devices.first { $0.displayName == "AirPods Pro" }
check("AirPods found", airpods != nil)
if let a = airpods {
    check("AirPods total 10800s", approx(a.totalSeconds, 10800), "got \(a.totalSeconds)")
    check("AirPods sessions == 2", a.sessionCount == 2, "got \(a.sessionCount)")
    check("AirPods longest 7170s", approx(a.longestSession, 7170), "got \(a.longestSession)")
    check("AirPods avg 75.2 dB", approx(a.avgDb, 75.2, tol: 0.06), "got \(a.avgDb)")
    check("AirPods >=80 1830s", approx(a.ge80Seconds, 1830), "got \(a.ge80Seconds)")
    check("AirPods active days == 3", a.activeDayCount == 3, "got \(a.activeDayCount)")
    check("AirPods daily avg 3600s", approx(a.dailyAvgSeconds, 3600), "got \(a.dailyAvgSeconds)")
}
let earpods = devices.first { $0.displayName == "EarPods" }
check("EarPods total 1200s", earpods.map { approx($0.totalSeconds, 1200) } ?? false,
      "got \(earpods?.totalSeconds ?? -1)")
check("EarPods avg 65.0 dB", earpods.map { approx($0.avgDb, 65.0, tol: 0.06) } ?? false,
      "got \(earpods?.avgDb ?? -1)")
check("Combined total 12000s", approx(combined.totalSeconds, 12000), "got \(combined.totalSeconds)")
check("Combined avg 74.8 dB", approx(combined.avgDb, 74.8, tol: 0.06), "got \(combined.avgDb)")
check("Combined sessions == 3", combined.sessionCount == 3, "got \(combined.sessionCount)")
check("Combined active days == 4", combined.activeDayCount == 4, "got \(combined.activeDayCount)")
check("Combined daily avg 2400s", approx(combined.dailyAvgSeconds, 2400), "got \(combined.dailyAvgSeconds)")

// 全局趋势与个人纪录汇总校验
let dailySum = library.dailyTotals.values.reduce(0, +)
check("Daily totals sum 12000s", approx(dailySum, 12000), "got \(dailySum)")
check("Longest day 2024-01-01 / 7170s",
      library.longestDay?.day == "2024-01-01" && approx(library.longestDay?.seconds ?? -1, 7170),
      "got \(String(describing: library.longestDay))")
check("Longest session 7170s on AirPods",
      approx(library.longestSession?.duration ?? -1, 7170) && library.longestSession?.deviceName == "AirPods Pro",
      "got \(String(describing: library.longestSession?.duration))")
check("Longest streak 3 days", library.longestStreak?.days == 3, "got \(String(describing: library.longestStreak?.days))")
check("Best month 2024-01 / 12000s",
      library.bestMonth?.month == "2024-01" && approx(library.bestMonth?.seconds ?? -1, 12000),
      "got \(String(describing: library.bestMonth))")
let hourlySum = library.hourlyTotals.values.reduce(0, +)
check("Hourly totals sum 12000s", approx(hourlySum, 12000), "got \(hourlySum)")
check("Hour 10 == 3600s", approx(library.hourlyTotals[10] ?? -1, 3600), "got \(library.hourlyTotals[10] ?? -1)")
check("Hour 11 == 3570s", approx(library.hourlyTotals[11] ?? -1, 3570), "got \(library.hourlyTotals[11] ?? -1)")
let bucketSum = library.volumeBuckets.reduce(0) { $0 + $1.seconds }
check("Volume buckets sum 12000s", approx(bucketSum, 12000), "got \(bucketSum)")
check("Bucket 60-70 == 2970s", approx(library.volumeBuckets[1].seconds, 2970), "got \(library.volumeBuckets[1].seconds)")
check("Bucket 70-80 == 7200s", approx(library.volumeBuckets[2].seconds, 7200), "got \(library.volumeBuckets[2].seconds)")
check("Combined avg session 3990s", approx(combined.avgSessionSeconds, 3990), "got \(combined.avgSessionSeconds)")

// 单设备汇总库与按日明细校验
if let a = airpods {
    let al = a.library
    check("AirPods daily sum 10800s", approx(al.dailyTotals.values.reduce(0, +), 10800),
          "got \(al.dailyTotals.values.reduce(0, +))")
    check("AirPods longest day 2024-01-01 / 7170s",
          al.longestDay?.day == "2024-01-01" && approx(al.longestDay?.seconds ?? -1, 7170),
          "got \(String(describing: al.longestDay))")
    check("AirPods streak 3 days", al.longestStreak?.days == 3, "got \(String(describing: al.longestStreak?.days))")
    check("AirPods Jan1 sessions == 1", (al.dailySessions["2024-01-01"] ?? []).count == 1,
          "got \((al.dailySessions["2024-01-01"] ?? []).count)")
    check("AirPods hour 20 == 3600s", approx(al.hourlyTotals[20] ?? -1, 3600), "got \(al.hourlyTotals[20] ?? -1)")
}
check("Jan1 combined avg dB 74.8", approx(library.avgDb(onDay: "2024-01-01") ?? -1, 74.8, tol: 0.15),
      "got \(library.avgDb(onDay: "2024-01-01") ?? -1)")
let allDaySessions = library.dailySessions.values.reduce(0) { $0 + $1.count }
check("Sessions across days == 3", allDaySessions == 3, "got \(allDaySessions)")

// 手动补记回归校验：复用原设备身份不重复拆设备、估算分贝不污染实测均值/高音量/分桶、排行榜排除补记
if let a = airpods {
    let manualSample = RawSample(
        start: ts(6, 14),
        end: ts(6, 15),
        db: 95,
        name: "已改名的 AirPods Pro",
        mfr: "",
        model: "AirPods Pro 2",
        lid: "",
        sourceName: "手动补记",
        isManual: true,
        deviceID: a.id
    )
    let withManual = engine.compute(samples: samples + [manualSample])
    check("Manual keeps device count == 2", withManual.devices.count == 2, "got \(withManual.devices.count)")
    let mergedAirpods = withManual.devices.first { $0.id == a.id }
    check("Manual merges into existing AirPods", mergedAirpods != nil)
    if let mergedAirpods {
        check("Manual adds total 14400s", approx(mergedAirpods.totalSeconds, 14400), "got \(mergedAirpods.totalSeconds)")
        check("Manual preserves measuredSeconds 10800s", approx(mergedAirpods.measuredSeconds, 10800),
              "got \(mergedAirpods.measuredSeconds)")
        check("Manual preserves avgDb 75.2 dB", approx(mergedAirpods.avgDb, 75.2, tol: 0.06),
              "got \(mergedAirpods.avgDb)")
        check("Manual preserves ge80Seconds 1830s", approx(mergedAirpods.ge80Seconds, 1830),
              "got \(mergedAirpods.ge80Seconds)")
    }
    let fullRange = Date(timeIntervalSince1970: ts(1, 0))..<Date(timeIntervalSince1970: ts(7, 0))
    let totalWithManual = engine.seconds(for: withManual.combined, in: fullRange, includeGaps: false, includeManual: true)
    let totalWithoutManual = engine.seconds(for: withManual.combined, in: fullRange, includeGaps: false, includeManual: false)
    check("Combined with manual == 15600s", approx(totalWithManual, 15600), "got \(totalWithManual)")
    check("Leaderboard excludes manual == 12000s", approx(totalWithoutManual, 12000), "got \(totalWithoutManual)")
    let manualBuckets = withManual.combined.library.volumeBuckets.reduce(0) { $0 + $1.seconds }
    check("Manual excluded from volumeBuckets 12000s", approx(manualBuckets, 12000), "got \(manualBuckets)")
}

// 跨午夜暂停空档一致性校验：完整报告与分日报告/seconds 相加必须完全相等
let midnightSamples: [RawSample] = [
    sample(ts(10, 23, 59, 40), ts(10, 23, 59, 50), 68, name: airPodsName, model: airPodsModel, lid: "AAAA"),
    sample(ts(11, 0, 0, 10), ts(11, 0, 0, 30), 68, name: airPodsName, model: airPodsModel, lid: "AAAA"),
]
let midnightComputed = engine.compute(samples: midnightSamples, countedGap: 60)
let day10Range = Date(timeIntervalSince1970: ts(10, 0))..<Date(timeIntervalSince1970: ts(11, 0))
let day11Range = Date(timeIntervalSince1970: ts(11, 0))..<Date(timeIntervalSince1970: ts(12, 0))
let day10Report = engine.report(for: midnightComputed.combined, in: day10Range)
let day11Report = engine.report(for: midnightComputed.combined, in: day11Range)
check("Midnight full == 50s", approx(midnightComputed.combined.totalSeconds, 50),
      "got \(midnightComputed.combined.totalSeconds)")
check("Midnight day10 report == 20s", approx(day10Report.totalSeconds, 20), "got \(day10Report.totalSeconds)")
check("Midnight day11 report == 30s", approx(day11Report.totalSeconds, 30), "got \(day11Report.totalSeconds)")
check("Midnight split sum == full", approx(day10Report.totalSeconds + day11Report.totalSeconds, midnightComputed.combined.totalSeconds))
check("Midnight seconds day10 == 20s", approx(engine.seconds(for: midnightComputed.combined, in: day10Range), 20))
check("Midnight seconds day11 == 30s", approx(engine.seconds(for: midnightComputed.combined, in: day11Range), 30))

// 同名不同厂商/型号设备：不得补算跨设备暂停空档，也不得合并为同一次会话
let sameNameSamples: [RawSample] = [
    RawSample(start: ts(12, 10, 0, 0), end: ts(12, 10, 5, 0), db: 66, name: "Pro", mfr: "Apple Inc.", model: "A1", lid: "L1"),
    RawSample(start: ts(12, 10, 5, 30), end: ts(12, 10, 10, 30), db: 68, name: "Pro", mfr: "Sony", model: "S1", lid: "L2"),
]
let sameNameComputed = engine.compute(samples: sameNameSamples, countedGap: 60)
check("Same-name different-model devices == 2", sameNameComputed.devices.count == 2, "got \(sameNameComputed.devices.count)")
check("Cross-device gap not counted (600s)", approx(sameNameComputed.combined.totalSeconds, 600),
      "got \(sameNameComputed.combined.totalSeconds)")
check("Cross-device sessions not merged == 2", sameNameComputed.combined.sessionCount == 2,
      "got \(sameNameComputed.combined.sessionCount)")

print(failures == 0 ? "ALL CHECKS PASSED" : "\(failures) CHECK(S) FAILED")
exit(failures == 0 ? 0 : 1)
