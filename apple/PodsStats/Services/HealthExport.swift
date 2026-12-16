// Apple 健康 ZIP/XML 导出归档本机流式解析器。

import Foundation
import ZIPFoundation

struct HealthExport: Codable {
    let samples: [RawSample]
    let date: Date

    private static let maxUncompressedXMLBytes: UInt64 = 2 * 1024 * 1024 * 1024
    private static let requiredDiskHeadroomBytes: UInt64 = 128 * 1024 * 1024
    // 控制单次导入上限，避免大型健康包在移动/头显端同时保留样本、时间轴与备份 JSON 时触发内存不足退出。
    fileprivate static let maxSampleCount = 600_000

    enum ImportError: LocalizedError {
        case missingXML, malformed, empty, corruptedArchive, tooLarge
        var errorDescription: String? {
            switch self {
            case .missingXML: return L10n.text("ZIP 中找不到健康导出文件。")
            case .malformed: return L10n.text("无法读取该健康导出文件。")
            case .empty: return L10n.text("文件没有可统计的耳机音频暴露记录。")
            case .corruptedArchive: return L10n.text("ZIP 归档校验失败，健康导出文件可能已损坏。")
            case .tooLarge: return L10n.text("健康导出文件体积或记录数超出本机安全上限，已中止导入。")
            }
        }
    }

    private static var backupURL: URL {
        get throws {
            let directory = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                         appropriateFor: nil, create: true)
            #if os(macOS)
            let root = directory.appendingPathComponent(Bundle.main.bundleIdentifier ?? "PodsStats", isDirectory: true)
            #else
            let root = directory
            #endif
            return root.appendingPathComponent("HealthImports").appendingPathComponent("Latest.json")
        }
    }

    private static var directoryAttributes: [FileAttributeKey: Any] {
        #if os(macOS)
        [.posixPermissions: 0o700]
        #else
        [.protectionKey: FileProtectionType.complete]
        #endif
    }

    static func hasBackup() throws -> Bool {
        try FileManager.default.fileExists(atPath: backupURL.path)
    }

    /// 仅将 JSON 解码失败或明确的数据格式错误视为备份损坏，排除锁屏数据保护或临时 I/O 故障导致的误判。
    static func isCorruptedBackupError(_ error: Error) -> Bool {
        if error is DecodingError { return true }
        if let importError = error as? ImportError {
            return importError == .malformed || importError == .corruptedArchive
        }
        return false
    }

    static func restore() throws -> HealthExport? {
        let url = try backupURL
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try autoreleasepool {
            let data = try Data(contentsOf: url)
            guard !data.isEmpty else { throw ImportError.malformed }
            return try JSONDecoder().decode(HealthExport.self, from: data)
        }
    }

    func save() throws {
        let url = try Self.backupURL
        var directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                attributes: Self.directoryAttributes)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        try autoreleasepool {
            let payload = try JSONEncoder().encode(self)
            #if os(macOS)
            try payload.write(to: url, options: .atomic)
            #else
            try payload.write(to: url, options: [.atomic, .completeFileProtection])
            #endif
        }
    }

    static func remove() throws {
        let url = try backupURL
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    }

    private static var fileAttributes: [FileAttributeKey: Any] {
        #if os(macOS)
        [.posixPermissions: 0o600]
        #else
        [.protectionKey: FileProtectionType.complete]
        #endif
    }

    static func read(_ url: URL) throws -> HealthExport {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if url.pathExtension.lowercased() != "zip" {
            let fileValues = try? url.resourceValues(forKeys: [.fileSizeKey])
            if let size = fileValues?.fileSize, size > 0, UInt64(size) > maxUncompressedXMLBytes {
                throw ImportError.tooLarge
            }
            return try parse(url)
        }
        let archive = try Archive(url: url, accessMode: .read)
        guard let entry = archive.first(where: {
            $0.type == .file && $0.path.split(separator: "/").last?.lowercased() == "export.xml"
                && !$0.path.hasPrefix("__MACOSX/")
        }) else { throw ImportError.missingXML }

        let declaredSize = UInt64(entry.uncompressedSize)
        guard declaredSize <= maxUncompressedXMLBytes else { throw ImportError.tooLarge }
        let tempRoot = FileManager.default.temporaryDirectory
        if let capValues = try? tempRoot.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]) {
            let available: Int64? = capValues.volumeAvailableCapacityForImportantUsage
                ?? capValues.volumeAvailableCapacity.map(Int64.init)
            if let available, available >= 0, UInt64(available) < declaredSize + requiredDiskHeadroomBytes {
                throw ImportError.tooLarge
            }
        }

        // 只读目标 XML 条目，归档成员名不会作为文件路径使用；边流式写入边限制实际解压体积并核验 CRC32。
        var directory = tempRoot.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false,
                                                attributes: directoryAttributes)
        defer { try? FileManager.default.removeItem(at: directory) }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        let xml = directory.appendingPathComponent("export.xml")
        guard FileManager.default.createFile(atPath: xml.path, contents: nil, attributes: fileAttributes) else {
            throw ImportError.malformed
        }
        let handle = try FileHandle(forWritingTo: xml)
        var writtenBytes: UInt64 = 0
        let extractedCRC: CRC32
        do {
            extractedCRC = try archive.extract(entry, bufferSize: 65_536, skipCRC32: false) { chunk in
                writtenBytes += UInt64(chunk.count)
                if writtenBytes > maxUncompressedXMLBytes {
                    throw ImportError.tooLarge
                }
                try handle.write(contentsOf: chunk)
            }
            try handle.close()
        } catch {
            try? handle.close()
            throw error
        }
        guard extractedCRC == entry.checksum else { throw ImportError.corruptedArchive }
        return try parse(xml)
    }

    private static func parse(_ url: URL) throws -> HealthExport {
        guard let input = InputStream(url: url) else { throw ImportError.malformed }
        let collector = ExportCollector()
        let parser = XMLParser(stream: input)
        parser.shouldResolveExternalEntities = false
        parser.delegate = collector
        let parsed = parser.parse()
        if collector.exceededSampleLimit { throw ImportError.tooLarge }
        guard parsed, collector.isHealthData else { throw ImportError.malformed }
        let rows = collector.rows
        collector.rows = []
        guard let latest = rows.lazy.map(\.end).max() else { throw ImportError.empty }
        return HealthExport(samples: rows, date: max(collector.exportDate ?? .distantPast,
                                                     Date(timeIntervalSince1970: latest)))
    }
}

private final class ExportCollector: NSObject, XMLParserDelegate {
    var rows: [RawSample] = []
    var exportDate: Date?
    var isHealthData = false
    var exceededSampleLimit = false
    private let dateFormatter: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return format
    }()
    private let isoDate = ISO8601DateFormatter()
    private let deviceFields = try! NSRegularExpression(
        pattern: "(?:^|,\\s*|<)(name|manufacturer|model|hardware|software|localIdentifier|FDA UDI|UDI Device Identifier|creation date):\\s*"
    )
    private var cachedDevice = ""
    private var fields: [String: String] = [:]

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes: [String: String]) {
        if elementName == "HealthData" { isHealthData = true }
        if elementName == "ExportDate", let value = attributes["value"] {
            exportDate = date(value)
        }
        guard elementName == "Record", attributes["type"] == "HKQuantityTypeIdentifierHeadphoneAudioExposure",
              let start = attributes["startDate"].flatMap(date),
              let end = attributes["endDate"].flatMap(date), end > start,
              let db = attributes["value"].flatMap({ Double($0.replacingOccurrences(of: ",", with: ".")) }),
              db.isFinite, (0...180).contains(db)
        else { return }
        let device = attributes["device"] ?? ""
        if device != cachedDevice {
            cachedDevice = device
            fields = [:]
            let text = device as NSString
            let matches = deviceFields.matches(in: device, range: NSRange(location: 0, length: text.length))
            for (index, match) in matches.enumerated() {
                let first = NSMaxRange(match.range)
                let last = index + 1 < matches.count ? matches[index + 1].range.location : text.length
                let value = text.substring(with: NSRange(location: first, length: last - first))
                    .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "<>")))
                fields[text.substring(with: match.range(at: 1))] = value
            }
        }
        if rows.count >= HealthExport.maxSampleCount {
            exceededSampleLimit = true
            parser.abortParsing()
            return
        }
        rows.append(RawSample(start: start.timeIntervalSince1970, end: end.timeIntervalSince1970, db: (db * 10).rounded() / 10,
                              name: fields["name"] ?? "", mfr: fields["manufacturer"] ?? "",
                              model: fields["model"] ?? "", lid: fields["localIdentifier"] ?? "",
                              sourceName: attributes["sourceName"]))
    }

    private func date(_ value: String) -> Date? {
        dateFormatter.date(from: value) ?? isoDate.date(from: value)
    }
}
