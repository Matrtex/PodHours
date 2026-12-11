import Foundation
import ZIPFoundation

struct HealthExport: Codable {
    let samples: [RawSample]
    let date: Date

    enum ImportError: LocalizedError {
        case missingXML, malformed, empty
        var errorDescription: String? {
            switch self {
            case .missingXML: return L10n.text("ZIP 中找不到健康导出文件。")
            case .malformed: return L10n.text("无法读取该健康导出文件。")
            case .empty: return L10n.text("文件没有可统计的耳机音频暴露记录。")
            }
        }
    }

    private static var backupURL: URL {
        get throws {
            let directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                        appropriateFor: nil, create: true)
            return directory.appendingPathComponent("ImportedHealthExport.json")
        }
    }

    static func restore() throws -> HealthExport? {
        let url = try backupURL
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(HealthExport.self, from: Data(contentsOf: url))
    }

    func save() throws {
        var url = try Self.backupURL
        try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtection])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    static func remove() throws {
        let url = try backupURL
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }

    static func read(_ url: URL) throws -> HealthExport {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if url.pathExtension.lowercased() != "zip" { return try parse(url) }
        let archive = try Archive(url: url, accessMode: .read)
        guard let entry = archive.first(where: {
            $0.type == .file && $0.path.split(separator: "/").last?.lowercased() == "export.xml"
                && !$0.path.hasPrefix("__MACOSX/")
        }) else { throw ImportError.missingXML }
        // 只读目标 XML 条目，归档成员名不会作为文件路径使用。
        var directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: [.protectionKey: FileProtectionType.complete])
        defer { try? FileManager.default.removeItem(at: directory) }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        let xml = directory.appendingPathComponent("export.xml")
        _ = try archive.extract(entry, to: xml)
        return try parse(xml)
    }

    private static func parse(_ url: URL) throws -> HealthExport {
        guard let input = InputStream(url: url) else { throw ImportError.malformed }
        let collector = ExportCollector()
        let parser = XMLParser(stream: input)
        parser.shouldResolveExternalEntities = false
        parser.delegate = collector
        guard parser.parse(), collector.isHealthData else { throw ImportError.malformed }
        guard let latest = collector.rows.map(\.end).max() else { throw ImportError.empty }
        return HealthExport(samples: collector.rows, date: max(collector.exportDate ?? .distantPast,
                                                               Date(timeIntervalSince1970: latest)))
    }
}

private final class ExportCollector: NSObject, XMLParserDelegate {
    var rows: [RawSample] = []
    var exportDate: Date?
    var isHealthData = false
    private let dateFormatter: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return format
    }()
    private var cachedDevice = ""
    private var fields: [String: String] = [:]

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes: [String: String]) {
        if elementName == "HealthData" { isHealthData = true }
        if elementName == "ExportDate", let value = attributes["value"] {
            exportDate = dateFormatter.date(from: value)
        }
        guard elementName == "Record", attributes["type"] == "HKQuantityTypeIdentifierHeadphoneAudioExposure",
              let start = attributes["startDate"].flatMap(dateFormatter.date(from:)),
              let end = attributes["endDate"].flatMap(dateFormatter.date(from:)), end > start,
              let db = attributes["value"].flatMap(Double.init), db.isFinite, (0...180).contains(db)
        else { return }
        let device = attributes["device"] ?? ""
        if device != cachedDevice {
            cachedDevice = device
            fields = [:]
            let content = device.firstIndex(of: ",").map { device[device.index(after: $0)...] } ?? device[...]
            for entry in content.split(separator: ",") {
                let pair = entry.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                if pair.count == 2 {
                    fields[pair[0]] = pair[1].trimmingCharacters(in: CharacterSet(charactersIn: "<>"))
                }
            }
        }
        rows.append(RawSample(start: start.timeIntervalSince1970, end: end.timeIntervalSince1970, db: db,
                              name: fields["name"] ?? "", mfr: fields["manufacturer"] ?? "",
                              model: fields["model"] ?? "", lid: fields["localIdentifier"] ?? ""))
    }
}
