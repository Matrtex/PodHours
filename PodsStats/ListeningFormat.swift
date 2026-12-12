import Foundation

/// 统一展示聆听时长、日期和设备图标。
enum Fmt {
    static func hm(_ s: Double) -> String {
        durationParts(s).map { "\($0.value) \($0.unit)" }.joined(separator: " ")
    }

    static func durationParts(_ seconds: Double) -> [(value: Int, unit: String)] {
        let minutes = Int((seconds / 60).rounded())
        if minutes >= 60 { return [(minutes / 60, "h"), (minutes % 60, "min")] }
        if minutes > 0 { return [(minutes, "min")] }
        return [(Int(seconds.rounded()), "s")]
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.year().month(.abbreviated).day().locale(L10n.locale))
    }

    static func time(_ d: Date) -> String { timeFmt.string(from: d) }

    static func dayKey(_ d: Date) -> String { keyFmt.string(from: d) }

    static func prettyDay(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let y = Int(p[0]), let m = Int(p[1]), let d = Int(p[2]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m, day: d)) else { return key }
        return self.date(date)
    }

    static func prettyMonth(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 2, let y = Int(p[0]), let m = Int(p[1]) else { return key }
        guard let date = Calendar.current.date(from: DateComponents(year: y, month: m)) else { return key }
        return date.formatted(.dateTime.year().month(.abbreviated).locale(L10n.locale))
    }

    static func symbol(for deviceName: String) -> String {
        HeadphoneCatalog.product(for: deviceName)?.symbol ?? "headphones"
    }

    static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()

    static let keyFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func updated(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(L10n.locale))
    }
}
