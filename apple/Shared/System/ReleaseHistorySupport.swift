import Foundation
import SwiftUI

/// PodHours / PodsStats 多平台共享的更新日志数据模型与离线历史目录。
enum ReleaseHistoryDefaults {
    static let autoCheckUpdatesKey = "preferences.autoCheckUpdates"
    static let releasesPage = URL(string: "https://github.com/Matrtex/PodHours-PodsStats/releases")!
    static let releaseNotesPage = URL(string: "https://github.com/Matrtex/PodHours-PodsStats/blob/main/RELEASE_NOTES.md")!
    /// 优先通过 PodHours 服务端代理从 GitHub 拉取并缓存，降低国内直连失败与限流风险。
    static let serverEndpoints: [URL] = [
        URL(string: "https://podhours.daipai.dev/api/v2/releases")!,
        URL(string: "https://podhours-api.daipai.dev/api/v2/releases")!,
    ]
    /// 服务端不可达时的 GitHub Releases API 直连兜底地址。
    static let githubEndpoint = URL(string: "https://api.github.com/repos/Matrtex/PodHours-PodsStats/releases?per_page=20")!

    /// 默认开启进入 App 后自动检查更新，用户可在设置中随时关闭。
    static var isAutoCheckUpdatesEnabled: Bool {
        (UserDefaults.standard.object(forKey: autoCheckUpdatesKey) as? Bool) ?? true
    }
}

enum UpdateCheckOutcome: Equatable {
    case updateAvailable(version: String, title: String, summary: String, page: URL, source: ReleaseHistorySource)
    case upToDate(version: String, source: ReleaseHistorySource)
    case failed
}

enum ReleaseHistorySource: Equatable {
    case server
    case github
    case bundled

    var badgeText: String {
        switch self {
        case .server: return L10n.text("在线 · 服务器")
        case .github: return L10n.text("在线 · GitHub")
        case .bundled: return L10n.text("离线内置")
        }
    }
}

private struct ServerReleaseEnvelope: Decodable {
    let source: String?
    let releases: [AppRelease]
}

struct AppRelease: Decodable, Identifiable {
    let tag: String
    let name: String?
    let notes: String?
    let published: Date?
    let htmlURL: URL?
    let draft: Bool
    let prerelease: Bool

    var id: String { tag }
    var version: String { tag.hasPrefix("v") || tag.hasPrefix("V") ? String(tag.dropFirst()) : tag }
    var page: URL { htmlURL ?? ReleaseHistoryDefaults.releasesPage.appendingPathComponent("tag").appendingPathComponent(tag) }

    enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case name
        case notes = "body"
        case published = "published_at"
        case htmlURL = "html_url"
        case draft, prerelease
    }
}

struct ChangelogItem: Identifiable {
    let id: String
    let version: String
    let stage: String
    let isMajor: Bool
    let title: String
    let bullets: [String]
    let published: Date?
    let isCurrent: Bool
    let isBundledFallback: Bool
    let page: URL
}

@MainActor
final class AppReleaseHistory: ObservableObject {
    @Published private(set) var releases: [AppRelease] = []
    @Published private(set) var source: ReleaseHistorySource = .bundled
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    @Published private(set) var lastChecked: Date?

    var installedVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "3.2.0"
    }

    var available: AppRelease? {
        releases.first { candidate in
            candidate.version.compare(installedVersion, options: .numeric) == .orderedDescending
        }
    }

    /// 仅在开启「进入 App 自动检查更新」时执行静默更新检查。
    func refreshIfAutoEnabled() async {
        guard ReleaseHistoryDefaults.isAutoCheckUpdatesEnabled else { return }
        await refresh(force: false)
    }

    /// 用户主动触发检查更新：强制联网校验并给出清晰结果摘要。
    func checkForUpdatesManually(language: String = L10n.language) async -> UpdateCheckOutcome {
        await refresh(force: true)
        if failed && releases.isEmpty {
            return .failed
        }
        if let latest = available {
            let normalizedLang = BuiltInReleaseCatalog.normalizeLanguage(language)
            let bullets = Self.parseReleaseBullets(latest.notes, language: normalizedLang)
            let summary = bullets.prefix(4).map { "• \($0)" }.joined(separator: "\n")
            let rawName = latest.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let title = rawName.isEmpty ? "PodsStats v\(latest.version)" : rawName
            return .updateAvailable(
                version: latest.version,
                title: title,
                summary: summary,
                page: latest.page,
                source: source
            )
        }
        if failed {
            return .failed
        }
        return .upToDate(version: installedVersion, source: source)
    }

    func refresh(force: Bool = false) async {
        guard !loading else { return }
        if !force, let lastChecked, !releases.isEmpty, Date().timeIntervalSince(lastChecked) < 600 { return }
        loading = true
        failed = false
        defer { loading = false }

        // 1) 优先从 PodHours 服务器代理读取（服务端负责从 GitHub 同步与缓存）
        for endpoint in ReleaseHistoryDefaults.serverEndpoints {
            if Task.isCancelled { return }
            if let (records, resolvedSource) = await fetchFromServer(endpoint: endpoint), !records.isEmpty {
                releases = records
                source = resolvedSource
                lastChecked = Date()
                return
            }
        }

        // 2) 服务器不可达时，自动直连 GitHub Releases API 兜底
        if Task.isCancelled { return }
        if let records = await fetchFromGitHub(), !records.isEmpty {
            releases = records
            source = .github
            lastChecked = Date()
            return
        }

        // 3) 均不可达时保留已有线上缓存或回退随包内置更新日志
        if !Task.isCancelled {
            if releases.isEmpty { source = .bundled }
            failed = true
        }
    }

    private func fetchFromServer(endpoint: URL) async -> ([AppRelease], ReleaseHistorySource)? {
        do {
            var request = URLRequest(url: endpoint)
            request.timeoutInterval = 8
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let envelope = try decoder.decode(ServerReleaseEnvelope.self, from: data)
            let valid = Self.normalizeReleases(envelope.releases)
            guard !valid.isEmpty else { return nil }
            let resolved: ReleaseHistorySource = (envelope.source == "github") ? .github : .server
            return (valid, resolved)
        } catch {
            return nil
        }
    }

    private func fetchFromGitHub() async -> [AppRelease]? {
        do {
            var request = URLRequest(url: ReleaseHistoryDefaults.githubEndpoint)
            request.timeoutInterval = 10
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let records = try decoder.decode([AppRelease].self, from: data)
            return Self.normalizeReleases(records)
        } catch {
            return nil
        }
    }

    private static func normalizeReleases(_ records: [AppRelease]) -> [AppRelease] {
        records
            .filter { !$0.draft && !$0.prerelease }
            .sorted { ($0.published ?? .distantPast) > ($1.published ?? .distantPast) }
    }

    /// 优先展示在线获取的最新发行说明，按当前语种智能解析分节；仅用内置日志补充历史版本或离线兜底。
    func mergedEntries(language: String, majorOnly: Bool = false, query: String = "") -> [ChangelogItem] {
        let installed = installedVersion
        let normalizedLang = BuiltInReleaseCatalog.normalizeLanguage(language)
        let builtIn = BuiltInReleaseCatalog.entries(for: normalizedLang)
        let builtInByVersion = Dictionary(builtIn.map { ($0.version, $0) }, uniquingKeysWith: { first, _ in first })
        var seenVersions = Set<String>()
        var items: [ChangelogItem] = []

        for online in releases where seenVersions.insert(online.version).inserted {
            let seed = builtInByVersion[online.version]
            let parsedBullets = Self.parseReleaseBullets(online.notes, language: normalizedLang)
            let rawName = online.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let isGenericName = rawName.isEmpty
                || rawName.lowercased().hasPrefix("podhours")
                || rawName.lowercased().hasPrefix("podsstats")
            let title = (!isGenericName ? rawName : nil) ?? seed?.title ?? (rawName.isEmpty ? "PodsStats \(online.version)" : rawName)
            items.append(ChangelogItem(
                id: online.tag,
                version: online.version,
                stage: seed?.stage ?? "GitHub",
                isMajor: seed?.isMajor ?? Self.looksLikeMajorVersion(online.version),
                title: title,
                bullets: parsedBullets.isEmpty ? (seed?.bullets ?? []) : parsedBullets,
                published: online.published,
                isCurrent: online.version == installed,
                isBundledFallback: false,
                page: online.page
            ))
        }

        for seed in builtIn where !seenVersions.contains(seed.version) {
            items.append(ChangelogItem(
                id: "v\(seed.version)",
                version: seed.version,
                stage: seed.stage,
                isMajor: seed.isMajor,
                title: seed.title,
                bullets: seed.bullets,
                published: nil,
                isCurrent: seed.version == installed,
                isBundledFallback: true,
                page: ReleaseHistoryDefaults.releasesPage.appendingPathComponent("tag/v\(seed.version)")
            ))
        }

        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { entry in
            if majorOnly && !entry.isMajor { return false }
            if trimmedQuery.isEmpty { return true }
            if entry.version.lowercased().contains(trimmedQuery) || "v\(entry.version)".lowercased().contains(trimmedQuery) {
                return true
            }
            if entry.title.lowercased().contains(trimmedQuery) { return true }
            return entry.bullets.contains { $0.lowercased().contains(trimmedQuery) }
        }
    }

    private static func parseReleaseBullets(_ body: String?, language: String) -> [String] {
        guard let body, !body.isEmpty else { return [] }
        let rawLines = body.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        var sections: [(heading: String, lines: [String])] = []
        var activeHeading = ""
        var activeLines: [String] = []
        for line in rawLines {
            if line.hasPrefix("### ") {
                if !activeLines.isEmpty { sections.append((activeHeading, activeLines)) }
                activeHeading = String(line.dropFirst(4)).trimmingCharacters(in: .whitespaces).lowercased()
                activeLines = []
            } else {
                activeLines.append(line)
            }
        }
        if !activeLines.isEmpty { sections.append((activeHeading, activeLines)) }
        let named = sections.filter { !$0.heading.isEmpty }
        let chosen: [String]
        if named.count >= 2 {
            let prefersZh = language.hasPrefix("zh")
            let hit = named.first { sec in
                prefersZh
                    ? (sec.heading.contains("中文") || sec.heading.contains("简体") || sec.heading.contains("繁體"))
                    : (sec.heading.contains("english") || sec.heading == "en")
            }
            chosen = (hit ?? named[0]).lines
        } else {
            chosen = rawLines
        }
        return chosen
            .filter { !$0.isEmpty && !$0.hasPrefix("## ") && !$0.hasPrefix("# ") && $0 != "---" }
            .map { line in
                var text = (line.hasPrefix("- ") || line.hasPrefix("* ")) ? String(line.dropFirst(2)) : line
                text = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
                return text.trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }
    }

    private static func looksLikeMajorVersion(_ version: String) -> Bool {
        let parts = version.split(separator: ".")
        return parts.count < 3 || parts[2] == "0"
    }
}
