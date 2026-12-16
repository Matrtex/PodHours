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
    struct Asset: Decodable, Hashable {
        let name: String
        let browserDownloadURL: URL
        let size: Int?

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
            case size
        }
    }

    let tag: String
    let name: String?
    let notes: String?
    let published: Date?
    let htmlURL: URL?
    let draft: Bool
    let prerelease: Bool
    let assets: [Asset]?

    var id: String { tag }
    var version: String { tag.hasPrefix("v") || tag.hasPrefix("V") ? String(tag.dropFirst()) : tag }
    var page: URL { htmlURL ?? ReleaseHistoryDefaults.releasesPage.appendingPathComponent("tag").appendingPathComponent(tag) }

    /// 按当前运行平台与芯片架构精确挑选 GitHub 安装包资产链接，绝不跨架构误选（如 Intel 误选 arm64 DMG）。
    var preferredAssetURL: URL? {
        #if os(macOS)
            #if arch(arm64)
                let suffixes = ["-macos-arm64-installer.dmg", "-macos-universal-installer.dmg"]
                let forbiddenTokens = ["x86_64", "intel"]
                let fallbackFile = "PodHours-\(version)-macos-arm64-installer.dmg"
            #else
                let suffixes = ["-macos-x86_64-installer.dmg", "-macos-universal-installer.dmg"]
                let forbiddenTokens = ["arm64", "apple-silicon"]
                let fallbackFile = "PodHours-\(version)-macos-x86_64-installer.dmg"
            #endif
        #elseif os(iOS)
            let suffixes = ["-ios-arm64-adhoc.ipa"]
            let forbiddenTokens = ["ipod-touch"]
            let fallbackFile = "PodHours-\(version)-ios-arm64-adhoc.ipa"
        #else
            let suffixes: [String] = []
            let forbiddenTokens: [String] = []
            let fallbackFile = ""
        #endif
        guard !suffixes.isEmpty else { return nil }
        if let assets {
            let trusted = assets.filter { asset in
                guard AppReleaseHistory.isTrustedGitHubHost(asset.browserDownloadURL.host) else { return false }
                let lower = asset.name.lowercased()
                return !forbiddenTokens.contains { lower.contains($0) }
            }
            for suffix in suffixes {
                if let hit = trusted.first(where: { $0.name.lowercased().hasSuffix(suffix) }) {
                    return hit.browserDownloadURL
                }
            }
            // 发布资产列表明确存在但缺少本机架构安装包时，返回 nil 回退 Release 页面，避免下载错误架构包。
            return nil
        }
        guard !fallbackFile.isEmpty else { return nil }
        return ReleaseHistoryDefaults.releasesPage
            .appendingPathComponent("download")
            .appendingPathComponent(tag)
            .appendingPathComponent(fallbackFile)
    }

    enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case name
        case notes = "body"
        case published = "published_at"
        case htmlURL = "html_url"
        case draft, prerelease, assets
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
    let assetURL: URL?
}

@MainActor
final class AppReleaseHistory: ObservableObject {
    @Published private(set) var releases: [AppRelease] = []
    @Published private(set) var source: ReleaseHistorySource = .bundled
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    @Published private(set) var lastChecked: Date?
    private var activeRefreshTask: Task<Void, Never>?
    private var activeRefreshID: UUID?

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

    /// 先限时探测能否直连 GitHub 下载对应安装包，不可达时自动回退 Release 页面。
    func resolveDownloadURL(for release: AppRelease) async -> URL {
        await resolveDownloadURL(assetURL: release.preferredAssetURL, fallbackPage: release.page)
    }

    func resolveDownloadURL(forVersion version: String, fallbackPage: URL) async -> URL {
        if let matched = releases.first(where: { $0.version == version }) {
            return await resolveDownloadURL(for: matched)
        }
        return fallbackPage
    }

    func resolveDownloadURL(assetURL: URL?, fallbackPage: URL) async -> URL {
        guard let assetURL, Self.isTrustedGitHubHost(assetURL.host) else {
            return fallbackPage
        }
        return await Self.probeDirectAssetReachable(assetURL) ? assetURL : fallbackPage
    }

    nonisolated static func isTrustedGitHubHost(_ host: String?) -> Bool {
        guard let host = host?.lowercased(), !host.isEmpty else { return false }
        return host == "github.com" || host.hasSuffix(".github.com") || host.hasSuffix(".githubusercontent.com")
    }

    private nonisolated static func probeDirectAssetReachable(_ url: URL) async -> Bool {
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 4.5
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("bytes=0-0", forHTTPHeaderField: "Range")
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            guard (200...299).contains(http.statusCode) else { return false }
            return isTrustedGitHubHost(http.url?.host ?? url.host)
        } catch {
            return false
        }
    }

    /// 用户主动触发检查更新：等待在途刷新或强制联网校验，绝不把未拉取的离线内置目录误报为“已是最新版”。
    func checkForUpdatesManually(language: String = L10n.language) async -> UpdateCheckOutcome {
        await refresh(force: true)
        if failed || source == .bundled || releases.isEmpty {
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
        return .upToDate(version: installedVersion, source: source)
    }

    func refresh(force: Bool = false) async {
        // 已有在途请求（如启动自动检查）时先等待其完成，避免手动检查被直接跳过而读取旧缓存。
        if let existing = activeRefreshTask {
            await existing.value
            if !force || (!failed && source != .bundled && !releases.isEmpty) {
                return
            }
        }
        if !force, let lastChecked, !releases.isEmpty, Date().timeIntervalSince(lastChecked) < 600 { return }
        let runID = UUID()
        let task = Task { [weak self] in
            guard let self else { return }
            await self.performRefresh()
        }
        activeRefreshID = runID
        activeRefreshTask = task
        await task.value
        if activeRefreshID == runID {
            activeRefreshTask = nil
            activeRefreshID = nil
        }
    }

    private func performRefresh() async {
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
                isMajor: Self.looksLikeMajorVersion(online.version),
                title: title,
                bullets: parsedBullets.isEmpty ? (seed?.bullets ?? []) : parsedBullets,
                published: online.published,
                isCurrent: online.version == installed,
                isBundledFallback: false,
                page: online.page,
                assetURL: online.preferredAssetURL
            ))
        }

        for seed in builtIn where !seenVersions.contains(seed.version) {
            items.append(ChangelogItem(
                id: "v\(seed.version)",
                version: seed.version,
                stage: seed.stage,
                isMajor: Self.looksLikeMajorVersion(seed.version),
                title: seed.title,
                bullets: seed.bullets,
                published: nil,
                isCurrent: seed.version == installed,
                isBundledFallback: true,
                page: ReleaseHistoryDefaults.releasesPage.appendingPathComponent("tag/v\(seed.version)"),
                assetURL: nil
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
        return parts.count >= 2 && parts[1] == "0" && (parts.count < 3 || parts[2] == "0")
    }
}
